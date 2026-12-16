import { register } from "node:module";
import { pathToFileURL } from "node:url";

const here = new URL("./stubs/", import.meta.url);
const map = {
  "@opencode/plugin": new URL("opencode-plugin.mjs", here).href,
};

register(
  new URL("./stub-loader.mjs", import.meta.url).href,
  pathToFileURL(process.cwd() + "/").href,
  { data: map },
);
