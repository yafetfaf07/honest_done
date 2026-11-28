import { create } from "zustand";
import type { User } from "~/models/domain";
import { fixtureUser } from "~/lib/fixtures/domain";

type SessionState = {
  user: User | null;
  accessToken: string | null;
  setSession: (accessToken: string, user: User) => void;
  clearSession: () => void;
};

export const useSessionStore = create<SessionState>((set) => ({
  user: fixtureUser,
  accessToken: "fixture-access-token",
  setSession: (accessToken, user) => set({ accessToken, user }),
  clearSession: () => set({ accessToken: null, user: null }),
}));
