#!/bin/bash
# Compila, em um Linux ARM64, o motor de IA e a voz para dentro de bolota/.
set -e
OUT="$(cd "$(dirname "$0")" && pwd)/bolota"
W=$(mktemp -d); cd "$W"
mkdir -p "$OUT/bin" "$OUT/voz"

git clone --depth 1 https://github.com/ggml-org/llama.cpp
cmake -S llama.cpp -B b-llama -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
  -DGGML_NATIVE=OFF -DGGML_OPENMP=OFF -DGGML_CPU_ARM_ARCH=armv8-a+crc \
  -DLLAMA_CURL=OFF -DLLAMA_OPENSSL=OFF -DLLAMA_BUILD_UI=OFF -DLLAMA_BUILD_WEBUI=OFF \
  -DLLAMA_BUILD_TESTS=OFF -DCMAKE_EXE_LINKER_FLAGS=-static
cmake --build b-llama --target llama-server -j"$(nproc)"

git clone --depth 1 https://github.com/espeak-ng/espeak-ng
cmake -S espeak-ng -B b-voz -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
  -DBUILD_TESTING=OFF -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_ASYNC=OFF \
  -DUSE_MBROLA=OFF -DCMAKE_EXE_LINKER_FLAGS=-static -DCMAKE_INSTALL_PREFIX="$W/inst"
cmake --build b-voz -j"$(nproc)"
cmake --install b-voz

strip b-llama/bin/llama-server
cp b-llama/bin/llama-server "$OUT/bin/"
cp "$W/inst/bin/espeak-ng" "$OUT/bin/"
strip "$OUT/bin/espeak-ng"
cp -r "$W/inst/share/espeak-ng-data" "$OUT/voz/"
# prova de que a voz funciona
"$OUT/bin/espeak-ng" --path="$OUT/voz" -v pt-br --stdout "teste" | wc -c
echo "Pronto."
