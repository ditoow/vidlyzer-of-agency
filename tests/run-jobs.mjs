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
	.replace('local JobTargets = require("../src/shared/JobTargets")', `local JobTargets = ${inlineModule("src/shared/JobTargets.luau")}`)
	.replace('local JobSight = require("../src/shared/JobSight")', `local JobSight = ${inlineModule("src/shared/JobSight.luau")}`);
await vm.loadstring(camera, "JobCamera", true)();
const editor = read("tests/JobEditor.luau")
	.replace(
		'local JobEditing = require("../src/shared/JobEditing")',
		`local JobEditing = ${inlineModule("src/shared/JobEditing.luau")}`,
	)
	.replace(
		'local JobEditorState = require("../src/client/JobEditorState")',
		`local JobEditorState = ${inlineModule("src/client/JobEditorState.luau")}`,
	);
await vm.loadstring(editor, "JobEditor", true)();
const editorAccess = read("tests/JobEditorAccess.luau").replace(
	'local JobEditorAccess = require("../src/server/JobEditorAccess")',
	`local JobEditorAccess = ${inlineModule("src/server/JobEditorAccess.luau")}`,
);
await vm.loadstring(editorAccess, "JobEditorAccess", true)();
const collaboration = read("tests/JobCollaboration.luau")
	.replace(
		'local Jobs = require("../src/server/Jobs")',
		`local Jobs = ${inlineModule("src/server/Jobs.luau")}`,
	)
	.replace(
		'local JobCollaboration = require("../src/server/JobCollaboration")',
		`local JobCollaboration = ${inlineModule("src/server/JobCollaboration.luau")}`,
	);
await vm.loadstring(collaboration, "JobCollaboration", true)();
const submission = read("tests/JobSubmission.luau")
	.replace(
		'local JobEditing = require("../src/shared/JobEditing")',
		`local JobEditing = ${inlineModule("src/shared/JobEditing.luau")}`,
	)
	.replace(
		'local JobSubmission = require("../src/server/JobSubmission")',
		`local JobSubmission = ${inlineModule("src/server/JobSubmission.luau")}`,
	);
await vm.loadstring(submission, "JobSubmission", true)();
console.log("Jobs, composition, camera, model objective, editor, and submission tests passed");
