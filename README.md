# voice-input-diag

A tiny CLI that loads a `.wav` file and runs it through [WhisperKit](https://github.com/argmaxinc/WhisperKit) with several different `DecodingOptions` combinations, so you can see which parameter tweaks produce output (or fail to) on the same audio.

Built to debug empty-transcription bugs in [VoiceInput](https://github.com/haha1903/voice-input-dist). When a user reports "I said something clearly and nothing came out," VoiceInput dumps the failing audio to disk; this tool replays that audio offline through the exact same model so you can compare parameter settings side by side without rebuilding the app.

## Why this exists

WhisperKit 0.15 + `large-v3-turbo` has at least two edge cases where decoding returns an empty string on clean speech:

1. **`usePrefillPrompt: true`** sometimes drives the decoder into an immediate-EOT branch on short-to-medium clips (~0.4 s, empty result).
2. **`chunkingStrategy: .none`** breaks down on clips near or past Whisper's 30-second context window.

The combo that worked on both short and long audio samples we tested: `usePrefillPrompt: false` + `chunkingStrategy: .vad`.

But rather than guess at parameters, this tool sweeps several combinations in one shot so you can see which one unblocks a specific clip.

## Install

```bash
git clone https://github.com/haha1903/voice-input-diag.git
cd voice-input-diag
swift build -c release
```

## Use

```bash
./.build/release/voice-input-diag path/to/audio.wav
```

The tool expects the `large-v3_turbo` model to already exist at:

```
~/Library/Application Support/VoiceInput/models/argmaxinc/whisperkit-coreml/openai_whisper-large-v3_turbo
```

That path is where VoiceInput downloads it on first launch. If you haven't run VoiceInput, point the tool at any directory containing that model — the path is hardcoded in `Sources/voice-input-diag/main.swift:12`, change it to taste.

## Sample output

```
Loading large-v3_turbo...
Audio: 82944 samples (5.18s)

[prefill=true,  chunk=none]       | 0.43s | (empty)
[prefill=false, chunk=none]       | 1.38s | '帐单详情的样子和iCostas完全不一样'
[prefill=false, chunk=vad]        | 1.36s | '帐单详情的样子和iCostas完全不一样'
[prefill=true,  chunk=vad]        | 0.39s | (empty)
[OLD APP DEFAULTS]                | 0.39s | (empty)
[no suppressBlank]                | 0.39s | (empty)
[auto-detect lang]                | 0.44s | (empty)
[no prefillPrompt]                | 1.35s | '帐单详情的样子和iCostas完全不一样'
[with timestamps]                 | 0.39s | (empty)
[temperature 0.2 + fallback 3]    | 2.29s | (empty)
[WhisperKit defaults-ish]         | 4.93s | '帐单行情的样子和I cost的完全不一样'
```

Quickly shows which configurations work on your audio; no need to rebuild the host app to experiment.

## License

[MIT](LICENSE).
