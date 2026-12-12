import { Action, ActionPanel, Color, Icon, List, open, showToast, Toast } from "@raycast/api";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { useEffect, useState } from "react";

const appPath = "/Applications/Tailscale.app";
const tailscale = `${appPath}/Contents/MacOS/Tailscale`;
const exec = promisify(execFile);

function runTailscale(args: string[], timeout: number) {
  return exec(tailscale, args, {
    env: { ...process.env, TAILSCALE_BE_CLI: "1" },
    timeout,
    maxBuffer: 8 * 1024 * 1024,
  });
}

type Peer = {
  ID: string;
  DNSName?: string;
  HostName?: string;
  ExitNode?: boolean;
};

type Status = {
  BackendState: string;
  CurrentTailnet?: { MagicDNSSuffix?: string };
  ExitNodeStatus?: { ID: string; Online: boolean; TailscaleIPs?: string[] } | null;
  Peer?: Record<string, Peer> | null;
};

async function readStatus(): Promise<Status> {
  const { stdout } = await runTailscale(["status", "--json"], 5000);
  return JSON.parse(stdout) as Status;
}

function describeConnection(status: Status | undefined) {
  if (!status) {
    return { title: "Status unavailable", subtitle: "Open Tailscale and refresh", icon: Icon.Warning, color: Color.Yellow };
  }
  if (status.BackendState === "Stopped") {
    return { title: "Tailscale off", subtitle: "Disconnected", icon: Icon.Power, color: Color.SecondaryText };
  }
  if (status.BackendState !== "Running") {
    const loginRequired = status.BackendState === "NeedsLogin";
    return {
      title: loginRequired ? "Sign in to Tailscale" : "Tailscale not connected",
      subtitle: loginRequired ? "Continue in the Tailscale app" : status.BackendState,
      icon: Icon.Warning,
      color: Color.Yellow,
    };
  }

  const exitNode = status.ExitNodeStatus;
  if (exitNode) {
    const peer = Object.values(status.Peer ?? {}).find(({ ID, ExitNode }) => ID === exitNode.ID || ExitNode);
    const name = peer?.DNSName?.split(".")[0] || peer?.HostName || exitNode.TailscaleIPs?.[0]?.split("/")[0] || "Unknown device";
    return {
      title: "Tailscale on",
      subtitle: `Exit node: ${name}${exitNode.Online ? "" : " (offline)"}`,
      icon: Icon.Globe,
      color: exitNode.Online ? Color.Green : Color.Yellow,
    };
  }
  const tailnet = status.CurrentTailnet?.MagicDNSSuffix;
  return {
    title: "Tailscale on",
    subtitle: tailnet ? `${tailnet} · No exit node` : "Connected · No exit node",
    icon: Icon.Network,
    color: Color.Green,
  };
}

export default function TailscaleControl() {
  const [status, setStatus] = useState<Status>();
  const [busy, setBusy] = useState(true);

  async function refresh() {
    setBusy(true);
    try {
      setStatus(await readStatus());
    } catch {
      setStatus(undefined);
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    void refresh();
  }, []);

  async function toggle() {
    setBusy(true);
    try {
      const current = await readStatus();
      if (current.BackendState === "Stopped" || current.BackendState === "Running") {
        const command = current.BackendState === "Running" ? "down" : "up";
        await runTailscale([command], 15000);
      }
    } catch {
      await showToast({ style: Toast.Style.Failure, title: "Could not finish changing Tailscale", message: "Check the current connection below." });
    } finally {
      await refresh();
    }
  }

  const connection = describeConnection(status);
  const canToggle = status?.BackendState === "Running" || status?.BackendState === "Stopped";

  return (
    <List isLoading={busy} searchBarPlaceholder="Tailscale connection">
      {!busy && (
        <List.Item
          title={connection.title}
          subtitle={connection.subtitle}
          icon={{ source: connection.icon, tintColor: connection.color }}
          actions={
            <ActionPanel>
              {canToggle && <Action title={status?.BackendState === "Running" ? "Turn Tailscale Off" : "Turn Tailscale On"} icon={Icon.Power} onAction={toggle} />}
              <Action title="Open Tailscale" icon={Icon.Network} onAction={() => open(appPath)} />
              <Action title="Refresh Status" icon={Icon.ArrowClockwise} onAction={refresh} />
            </ActionPanel>
          }
        />
      )}
    </List>
  );
}
