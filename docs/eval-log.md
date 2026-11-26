# AI Evaluation Log — Mental Zen

## Run 1 — Offline Dart Lexicon Baseline (2026-11-28)
- **Dataset:** `assets/eval/entries.json` (30 labeled entries)
- **Engine:** `LexiconScorer` (`lib/features/insight/domain/lexicon_scorer.dart`)
- **Prompt Version:** `1.0.0` (remote Gemini live run: unmeasured — requires deployed `GEMINI_API_KEY`)
- **Accuracy:** `0.800` (24 / 30 correct)
- **Cohen's Kappa ($\kappa$):** `0.651`
- **Total Baseline Runtime (30 entries):** `14 ms`
- **Remote Model p95 Latency:** unmeasured
- **Remote Fallback Rate:** unmeasured

### Documented Baseline Misses (Cause Analysis)
1. `pos_03` (`standard_positive`, truth `1`, pred `-1`, score `-0.40`): Matched `"hard"` in `"Hard work really paid off"` as a negative stem.
2. `adv_02` (`sarcasm`, truth `-1`, pred `1`, score `0.80`): Matched `"fantastic"` literally without detecting ironic context.
3. `adv_03` (`double_negative`, truth `1`, pred `-1`, score `-0.65`): Single-window negation inverted `"relieved"` in `"cannot say that I am not relieved"`.
4. `adv_04` (`emoji_only`, truth `-1`, pred `0`, score `0.00`): Alphabetic tokenizer ignores emoji characters.
5. `adv_07` (`hedged`, truth `0`, pred `1`, score `1.00`): Matched positive token while missing hedging qualifiers.
6. `adv_09` (`understatement`, truth `0`, pred `-1`, score `-0.80`): Strong negative stem outweighed mild framing.
