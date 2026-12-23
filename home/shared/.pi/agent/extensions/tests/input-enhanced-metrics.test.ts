import { test } from "vite-plus/test";
import { cacheHitPercent } from "../input-enhanced/metrics.ts";

test("cache hit percentage is cache reads over all prompt tokens", () => {
	const hit = cacheHitPercent({ input: 800, output: 100, cacheRead: 9200, cacheWrite: 0, cost: 0 });
	if (hit !== 92) throw new Error(`Expected 92, got ${hit}`);
});

test("cache hit percentage counts cache writes in the prompt total", () => {
	if (cacheHitPercent({ input: 0, output: 0, cacheRead: 500, cacheWrite: 500, cost: 0 }) !== 50) {
		throw new Error("Expected cache writes to count as uncached prompt tokens");
	}
});

test("cache hit percentage is absent without prompt tokens", () => {
	if (cacheHitPercent({ input: 0, output: 50, cacheRead: 0, cacheWrite: 0, cost: 0 }) !== undefined) {
		throw new Error("Expected undefined when the turn has no prompt tokens");
	}
});
