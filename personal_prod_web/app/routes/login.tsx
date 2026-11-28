import { Link } from "react-router";
import { Button } from "~/components/ui/button";

export default function Login() {
  return <AuthPage title="Welcome back" description="Sign in to return to the work that matters." link="/register" linkLabel="Create an account" />;
}

function AuthPage({ title, description, link, linkLabel }: { title: string; description: string; link: string; linkLabel: string }) {
  return (
    <main id="main-content" className="mx-auto flex min-h-dvh max-w-md flex-col justify-center px-6">
      <p className="font-heading text-lg font-semibold">Personal</p>
      <h1 className="mt-12 font-heading text-3xl font-semibold">{title}</h1>
      <p className="mt-2 text-sm leading-6 text-muted-foreground">{description}</p>
      <form className="mt-8 space-y-4">
        <label className="block text-sm font-medium">Email<input name="email" type="email" autoComplete="email" className="mt-2 h-11 w-full rounded-lg border border-border bg-input px-3 text-base outline-none focus-visible:ring-2 focus-visible:ring-ring" /></label>
        <label className="block text-sm font-medium">Password<input name="password" type="password" autoComplete="current-password" className="mt-2 h-11 w-full rounded-lg border border-border bg-input px-3 text-base outline-none focus-visible:ring-2 focus-visible:ring-ring" /></label>
        <Button type="submit" className="w-full">Continue</Button>
      </form>
      <p className="mt-6 text-sm text-muted-foreground">{linkLabel} <Link className="text-primary underline-offset-4 hover:underline" to={link}>Continue</Link></p>
    </main>
  );
}
