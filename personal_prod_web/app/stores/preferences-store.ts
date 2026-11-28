import { create } from "zustand";

type PreferencesState = {
  remindersEnabled: boolean;
  compactMode: boolean;
  apiKey: string;
  setRemindersEnabled: (enabled: boolean) => void;
  setCompactMode: (enabled: boolean) => void;
  setApiKey: (apiKey: string) => void;
};

export const usePreferencesStore = create<PreferencesState>((set) => ({
  remindersEnabled: true,
  compactMode: false,
  apiKey: "",
  setRemindersEnabled: (remindersEnabled) => set({ remindersEnabled }),
  setCompactMode: (compactMode) => set({ compactMode }),
  setApiKey: (apiKey) => set({ apiKey }),
}));
