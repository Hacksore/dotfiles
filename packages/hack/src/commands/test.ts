import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import {
  type ContainerRuntime,
  getContainerRunCommand,
  resolveContainerRuntime,
} from "../constants.ts";
import { CommandError, runCommand } from "../utils.ts";

type TestOptions = {
  nightly: boolean;
  frozenLock: boolean;
  remote: boolean;
  skipCargo: boolean;
  runtime?: ContainerRuntime;
};

function getContainerTestArgs(options: TestOptions): string[] {
  const args: string[] = [];

  if (options.nightly) args.push("--nightly");
  if (options.frozenLock) args.push("--frozen-lock");
  if (options.remote) args.push("--remote");
  if (options.skipCargo) args.push("--skip-cargo");

  return args;
}

const isInsideContainer = (): boolean => {
  return (
    process.env.HACK_CONTAINER === "1" ||
    fs.existsSync("/.dockerenv") ||
    fs.existsSync("/.finchenv") ||
    fs.existsSync("/.applecontainerenv")
  );
};

/**
 * Spawns a container to run tests if not already inside one.
 * @returns {Promise<boolean>} Returns true if a container was spawned, false otherwise.
 */
const spawnContainer = async (options: TestOptions): Promise<boolean> => {
  const isContainer = isInsideContainer();
  const isCodespace = Boolean(process.env.CODESPACES);
  if (isContainer && !isCodespace) {
    return false;
  }

  const runtime = resolveContainerRuntime(options.runtime);
  const command = getContainerRunCommand(
    runtime,
    getContainerTestArgs(options),
  );

  // spawn container
  try {
    await runCommand(command);
  } catch (error) {
    if (error instanceof CommandError) {
      console.error("\nTest failed while running:");
      console.error(error.command);
      console.error(`Container runtime exited with code ${error.exitCode}`);
    } else {
      console.error("Test failed:", error);
    }
    process.exit(1);
  }

  return true;
};

export async function handleTest(options: TestOptions) {
  const spawnedContainer = await spawnContainer(options);
  if (spawnedContainer) {
    return;
  }

  const { frozenLock, remote, skipCargo } = options;
  const nvimBin = options.nightly ? "nvim-nightly" : "nvim-stable";

  // print a nice table of all the options enabled
  console.log("🧪 Running tests with the following options:");
  console.table({
    "Neovim Nightly": options.nightly,
    "Frozen Lockfile": frozenLock,
    "Remote Dotfiles": remote,
    "Skip Cargo Install": skipCargo,
  });

  if (!skipCargo) {
    console.log("🚚 Installing cargo...");
    await runCommand(
      `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain nightly`,
    );

    process.env.PATH = `${os.homedir()}/.cargo/bin:${process.env.PATH}`;
  }

  const workspace = fs.mkdtempSync(path.join(os.tmpdir(), "nvim-test-"));
  process.env.XDG_CONFIG_HOME = path.join(workspace, "config");
  process.env.XDG_DATA_HOME = path.join(workspace, "data");
  process.env.XDG_CACHE_HOME = path.join(workspace, "cache");
  const configDir = path.join(process.env.XDG_CONFIG_HOME, "nvim");
  if (remote) {
    await runCommand(
      "git clone https://github.com/Hacksore/dotfiles.git /app/remote-dotfiles",
    );
  }
  const source = remote ? "/app/remote-dotfiles" : "/app/localdotfiles";
  fs.cpSync(path.join(source, ".config/nvim"), configDir, { recursive: true });

  process.env.NVIM_FROZEN_LOCK = frozenLock ? "1" : "0";

  const runSpec = async (name: string) => {
    process.env.XDG_STATE_HOME = path.join(workspace, name);
    process.env.NVIM_SPEC = `test/nvim/spec/${name}_spec.lua`;
    await runCommand(
      `timeout 15m ${nvimBin} --headless -V1${workspace}/${name}.log --cmd "lua require('test.nvim.support.startup')" -c "luafile test/nvim/run.lua"`,
    );
  };

  process.env.XDG_STATE_HOME = path.join(workspace, "bootstrap");
  // Headless MasonInstall waits for both packages and exits nonzero on failure.
  await runCommand(
    `timeout 10m ${nvimBin} --headless -c "MasonInstall typescript-language-server rust-analyzer" -c 'if v:errmsg != "" | cquit 1 | endif' -c 'qa!'`,
  );
  const originalLock = path.join(source, ".config/nvim/lazy-lock.json");
  const testLock = path.join(configDir, "lazy-lock.json");
  if (frozenLock) {
    // Bootstrap records its own lazy.nvim checkout in the writable lockfile.
    fs.copyFileSync(originalLock, testLock);
  }
  await runSpec("maintenance");
  await runCommand(
    `diff -u --color=always ${originalLock} ${testLock}${frozenLock ? "" : " || test $? -eq 1"}`,
  );
  await runSpec("editor");
}
