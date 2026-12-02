# Third-party notices

KothaNote includes the following third-party components. They are bundled so the app can work
fully offline. No component sends data over the network.

## sherpa-onnx

- Version: 2.0.2
- Copyright: Xiaomi Corporation and sherpa-onnx contributors
- License: Apache License 2.0
- Source: https://github.com/k2-fsa/sherpa-onnx
- License text: https://github.com/k2-fsa/sherpa-onnx/blob/master/LICENSE

The Android AAR (`app/libs/sherpa-onnx-2.0.2.aar`) contains the sherpa-onnx JNI libraries and
ONNX Runtime native libraries for `arm64-v8a` and `armeabi-v7a`.

## ONNX Runtime

- Copyright: Microsoft Corporation and ONNX Runtime contributors
- License: MIT
- Source: https://github.com/microsoft/onnxruntime
- License text: https://github.com/microsoft/onnxruntime/blob/main/LICENSE

ONNX Runtime is distributed inside the sherpa-onnx AAR.

## Meta Omnilingual ASR 300M (CTC, int8)

- Model: `omnilasr` 300M CTC, quantized to int8, packaged for sherpa-onnx
- Copyright: Meta Platforms, Inc. and affiliates
- License: Apache License 2.0
- Source: https://github.com/facebookresearch/omnilingual-asr
- Model files:
  https://huggingface.co/csukuangfj/sherpa-onnx-omnilingual-asr-1600-languages-300M-ctc-int8-2025-11-12
- License text: https://www.apache.org/licenses/LICENSE-2.0

The app bundles `model.int8.onnx` and `tokens.txt` from the sherpa-onnx conversion of the model.
It recognises 1,600+ languages, including Bengali in Bengali script, and runs entirely on the
phone.

## Poppins

- Copyright: Indian Type Foundry
- License: SIL Open Font License 1.1
- Source: https://github.com/itfoundry/Poppins

The app bundles the Latin WOFF2 subsets in `app/src/main/assets/fonts/`.

## Hind Siliguri

- Copyright: Indian Type Foundry
- License: SIL Open Font License 1.1
- Source: https://github.com/itfoundry/hind-siliguri

The app bundles the Bengali and Latin WOFF2 subsets in `app/src/main/assets/fonts/`.

## AndroidX / Kotlin standard library

The build uses the Kotlin standard library (`org.jetbrains.kotlin:kotlin-stdlib`) at runtime
because the sherpa-onnx AAR is written in Kotlin.

- Kotlin standard library — Apache License 2.0
- Source: https://github.com/JetBrains/kotlin
