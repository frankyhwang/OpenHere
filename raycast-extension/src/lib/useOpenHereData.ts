import { showToast, Toast } from "@raycast/api";
import { useCallback, useEffect, useState } from "react";
import {
  fetchOpenHereState,
  OpenHereNotInstalledError,
  OpenHereState,
  OpenHereUpgradeRequiredError,
  resolveActiveFinderTarget,
  runOpenHereCli,
  TargetResolution,
} from "./openhere";

export interface UseOpenHereDataResult {
  state: OpenHereState | null;
  target: TargetResolution;
  isLoading: boolean;
  errorKind: "not-installed" | "upgrade-needed" | "error" | null;
  errorMessage?: string;
  reload: (options?: { rescan?: boolean }) => Promise<void>;
  rescan: () => Promise<void>;
}

export function useOpenHereData(): UseOpenHereDataResult {
  const [state, setState] = useState<OpenHereState | null>(null);
  const [target, setTarget] = useState<TargetResolution>({ path: null, source: "fallback" });
  const [isLoading, setIsLoading] = useState(true);
  const [errorKind, setErrorKind] = useState<"not-installed" | "upgrade-needed" | "error" | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | undefined>(undefined);

  const reload = useCallback(async (options?: { rescan?: boolean }) => {
    setIsLoading(true);
    setErrorKind(null);
    setErrorMessage(undefined);
    try {
      const [nextState, nextTarget] = await Promise.all([
        fetchOpenHereState({ rescan: options?.rescan }),
        resolveActiveFinderTarget(),
      ]);
      setState(nextState);
      setTarget(nextTarget);
    } catch (err) {
      if (err instanceof OpenHereNotInstalledError) {
        setErrorKind("not-installed");
      } else if (err instanceof OpenHereUpgradeRequiredError) {
        setErrorKind("upgrade-needed");
      } else {
        setErrorKind("error");
        setErrorMessage(err instanceof Error ? err.message : String(err));
      }
      setState(null);
    } finally {
      setIsLoading(false);
    }
  }, []);

  const rescan = useCallback(async () => {
    const toast = await showToast({ style: Toast.Style.Animated, title: "Rescanning installed tools…" });
    try {
      await runOpenHereCli(["refresh"], 15000);
      await reload({ rescan: false });
      toast.style = Toast.Style.Success;
      toast.title = "Rescanned terminals, editors & AI agents";
    } catch (err) {
      toast.style = Toast.Style.Failure;
      toast.title = "Rescan failed";
      toast.message = err instanceof Error ? err.message : String(err);
    }
  }, [reload]);

  useEffect(() => {
    void reload();
  }, [reload]);

  return { state, target, isLoading, errorKind, errorMessage, reload, rescan };
}
