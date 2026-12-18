class_name RandomUtils
extends RefCounted

# Weighted random integer in [1, 4], skewed toward 1. Two approaches
# provided -- pick whichever's easier to reason about for your use case.

# --- Option A: explicit weights table ---------------------------------------
# The most direct way to control this: bigger number = more likely. These
# don't need to sum to 1 (or any particular total) -- they're normalized
# automatically, so [4, 3, 2, 1] and [40, 30, 20, 10] behave identically.
const DEFAULT_WEIGHTS: Array[float] = [4.0, 3.0, 2.0, 1.0]  # weight for 1, 2, 3, 4


static func weighted_choice(weights: Array[float] = DEFAULT_WEIGHTS) -> int:
	var total := 0.0
	for w in weights:
		total += w

	var roll := randf() * total
	var cumulative := 0.0
	for i in range(weights.size()):
		cumulative += weights[i]
		if roll < cumulative:
			return i + 1

	return weights.size()  # float rounding fallback -- lands on the last bucket


# --- Option B: continuous curve ---------------------------------------------
# No table to hand-tune -- one knob (bias) controls the whole skew.
# bias = 1.0 is uniform (no weighting at all). Each increase above 1.0
# pushes the distribution harder toward 1; values below 1.0 push toward 4
# instead. Useful if you want to animate/adjust the skew at runtime rather
# than picking fixed per-value weights.
static func weighted_low(bias: float = 2.0) -> int:
	var t := pow(randf(), bias)  # skews a uniform 0..1 sample toward 0
	return clampi(1 + floori(t * 4.0), 1, 4)
