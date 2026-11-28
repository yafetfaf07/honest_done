import { Link } from "react-router";
import { Button } from "~/components/ui/button";

export default function Register() {
  return (
    <main id="main-content" className="mx-auto flex min-h-dvh max-w-md flex-col justify-center px-6">
      <p className="font-heading text-lg font-semibold">Personal</p>
      <h1 className="mt-12 font-heading text-3xl font-semibold">Start with what matters</h1>
      <p className="mt-2 text-sm leading-6 text-muted-foreground">Create a private space for your goals and daily practice.</p>
      <form className="mt-8 space-y-4">
        <label className="block text-sm font-medium">Name<input name="name" autoComplete="name" className="mt-2 h-11 w-full rounded-lg border border-border bg-input px-3 text-base" /></label>
        <label className="block text-sm font-medium">Email<input name="email" type="email" autoComplete="email" className="mt-2 h-11 w-full rounded-lg border border-border bg-input px-3 text-base" /></label>
        <label className="block text-sm font-medium">Password<input name="password" type="password" autoComplete="new-password" className="mt-2 h-11 w-full rounded-lg border border-border bg-input px-3 text-base" /></label>
        <Button type="submit" className="w-full">Create account</Button>
      </form>
      <p className="mt-6 text-sm text-muted-foreground">Already have an account? <Link className="text-primary underline-offset-4 hover:underline" to="/login">Sign in</Link></p>
    </main>
  );
}
