# Choosing a method

| Situation | Method |
|---|---|
| Known bounds, keep overshoot visible | `scale` / `scaleFrom0To1` |
| Known bounds, must stay in range | `clampedScaleFrom0To1` |
| Compare against a distribution | `zScoreNormalised` |
| Outliers present | `robustNormalised`, `winsorisedMinMaxNormalised` |
| Probabilities from scores | `softmax` |
| Only order matters | `rankNormalised` |
| Fit once, transform many | `MinMaxScaler`, `StandardScaler`, `RobustScaler` |
