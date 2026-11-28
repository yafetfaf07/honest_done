import { type RouteConfig, index, layout, route } from "@react-router/dev/routes";

export default [
	route("login", "routes/login.tsx"),
	route("register", "routes/register.tsx"),
	route("onboarding", "routes/onboarding.tsx"),
	route("install", "routes/install.tsx"),
	layout("routes/app-layout.tsx", [
		index("routes/home.tsx"),
		route("plan", "routes/plan.tsx"),
		route("goals", "routes/goals.tsx"),
		route("goals/:goalId", "routes/goal-detail.tsx"),
		route("focus", "routes/focus.tsx"),
		route("verify/:taskId", "routes/verify.tsx"),
		route("progress", "routes/progress.tsx"),
		route("settings", "routes/settings.tsx"),
	]),
] satisfies RouteConfig;
