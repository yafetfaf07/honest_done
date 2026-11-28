import { PageHeader } from "~/components/page-header";

export function PlaceholderPage({ title, description }: { title: string; description: string }) {
  return (
    <>
      <PageHeader title={title} description={description} />
      <div className="mt-8 rounded-xl border border-dashed border-border bg-card p-8 text-center">
        <p className="font-medium">Your workspace is ready for this view.</p>
        <p className="mx-auto mt-2 max-w-md text-sm leading-6 text-muted-foreground">This slice is fixture-backed while the matching backend contract is being implemented.</p>
      </div>
    </>
  );
}
