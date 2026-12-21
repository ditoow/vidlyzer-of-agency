import { readFileSync } from "node:fs";
import { LuauState } from "luau-web";

const read = path => readFileSync(path, "utf8");
const inlineModule = path => `(function()\n${read(path)}\nend)()`;
const suite = read("tests/JobModelPhoto.luau").replace(
	'local JobTargets = require("../src/shared/JobTargets")',
	`local JobTargets = ${inlineModule("src/shared/JobTargets.luau")}`,
).replace(
	'local Jobs = require("../src/server/Jobs")',
	`local Jobs = ${inlineModule("src/server/Jobs.luau")}`,
).replace(
	'local JobModelPhoto = require("../src/server/JobModelPhoto")',
	`local JobModelPhoto = ${inlineModule("src/server/JobModelPhoto.luau")}`,
).replace(
	'local scoreComposition = require("../src/server/JobComposition")',
	`local scoreComposition = ${inlineModule("src/server/JobComposition.luau")}`,
);
const vm = await LuauState.createAsync();
await vm.loadstring(suite, "JobModelPhoto", true)();
const jobs = read("tests/Jobs.luau")
	.replace('local Jobs = require("../src/server/Jobs")', `local Jobs = ${inlineModule("src/server/Jobs.luau")}`)
	.replace('local score = require("../src/server/JobComposition")', `local score = ${inlineModule("src/server/JobComposition.luau")}`);
await vm.loadstring(jobs, "Jobs", true)();
const composition = read("tests/JobComposition.luau").replace(
	'local score = require("../src/server/JobComposition")',
	`local score = ${inlineModule("src/server/JobComposition.luau")}`,
);
await vm.loadstring(composition, "JobComposition", true)();
const camera = read("tests/JobCamera.luau")
	.replace('local Photo = require("../src/client/JobCameraPhoto")', `local Photo = ${inlineModule("src/client/JobCameraPhoto.luau")}`)
	.replace('local JobTargets = require("../src/shared/JobTargets")', `local JobTargets = ${inlineModule("src/shared/JobTargets.luau")}`);
await vm.loadstring(camera, "JobCamera", true)();
console.log("Jobs, composition, camera, and model objective tests passed");
