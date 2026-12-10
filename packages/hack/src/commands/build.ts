import { spawnSync } from "node:child_process";
import fs from "node:fs";
import ora from "ora";
import picocolors from "picocolors";
import {
  type ContainerRuntime,
  getContainerBuildCommand,
  getContainerRuntimeDisplayName,
  resolveContainerRuntime,
} from "../constants.ts";
import { runCommandWithOutput } from "../utils.ts";

function sanitizeNvimRef(value: string, fallback: string): string {
  if (/^(latest|nightly|v\d+\.\d+\.\d+|[0-9a-f]{40})$/.test(value)) {
    return value;
  }
  return fallback;
}

function nvimBuildArgs(): string {
  const envStable = process.env.NVIM_STABLE_VERSION;
  const envNightly = process.env.NVIM_NIGHTLY_VERSION;
  let stable = envStable;
  let nightly = envNightly;

  if (!stable || !nightly) {
    const script = "scripts/resolve-nvim-version.sh";
    if (fs.existsSync(script)) {
      const result = spawnSync("bash", [script], {
        encoding: "utf8",
        env: { ...process.env, GITHUB_OUTPUT: "" },
      });
      if (result.status === 0) {
        const values = new Map<string, string>();
        for (const line of (result.stdout ?? "").split("\n")) {
          const index = line.indexOf("=");
          if (index === -1) continue;
          values.set(line.slice(0, index), line.slice(index + 1).trim());
        }
        stable = stable || values.get("stable_tag");
        nightly = nightly || values.get("nightly_sha");
      } else if (result.stderr) {
        console.warn(result.stderr.trim());
      }
    }
  }

  stable = sanitizeNvimRef(stable || "latest", "latest");
  nightly = sanitizeNvimRef(nightly || "nightly", "nightly");
  return `--build-arg NVIM_STABLE_VERSION=${stable} --build-arg NVIM_NIGHTLY_VERSION=${nightly}`;
}

function formatElapsed(ms: number): string {
  const s = Math.floor(ms / 1000);
  if (s < 60) return `${s}s`;
  const m = Math.floor(s / 60);
  const rem = s % 60;
  return rem ? `${m}m ${rem}s` : `${m}m`;
}

export async function handleBuild(options?: { runtime?: ContainerRuntime }) {
  const runtime = resolveContainerRuntime(options?.runtime);
  const runtimeName = getContainerRuntimeDisplayName(runtime);
  const start = Date.now();
  const spinner = ora(
    `Building ${runtimeName} image (${formatElapsed(0)})`,
  ).start();

  const interval = setInterval(() => {
    spinner.text = `Building ${runtimeName} image (${formatElapsed(Date.now() - start)})`;
  }, 1000);

  try {
    const result = await runCommandWithOutput(
      getContainerBuildCommand(runtime, nvimBuildArgs()),
    );

    clearInterval(interval);
    const duration = formatElapsed(Date.now() - start);

    if (result.success) {
      spinner.stopAndPersist({
        symbol: "✅",
        text: picocolors.green(`BUILD SUCCEEDED (${duration})`),
      });
    } else {
      spinner.stopAndPersist({
        symbol: "🛑",
        text: picocolors.red(`BUILD FAILED (${duration})`),
      });
      console.error("\nBuild output:");
      console.error(result.output);
      console.error("\nError output:");
      console.error(result.error);
      process.exit(1);
    }
  } catch (error) {
    clearInterval(interval);
    const duration = formatElapsed(Date.now() - start);
    spinner.fail(`Build failed (${duration})`);
    console.error("Build failed:", error.message);
    process.exit(1);
  }
}
