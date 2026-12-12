import { open, showHUD } from "@raycast/api";
import { homedir } from "node:os";
import { join } from "node:path";

export default async function openDotfiles() {
  try {
    await open(join(homedir(), ".dotfiles"));
  } catch {
    await showHUD("Could not open ~/.dotfiles");
  }
}
