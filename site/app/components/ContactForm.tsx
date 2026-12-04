"use client";

import { useActionState, useEffect, useRef } from "react";
import { sendMessage, type ContactState } from "../actions";

const FIELD =
  "w-full rounded-xl border border-line bg-paper px-4 py-3 text-[0.9375rem] text-text outline-none transition-[border-color,box-shadow] placeholder:text-faint focus:border-faint focus:ring-4 focus:ring-text/[0.06]";

function Field({ label, error, children }: { label: string; error?: string; children: React.ReactNode }) {
  return (
    <label className="flex flex-col gap-2">
      <span className="text-sm font-medium text-text">{label}</span>
      {children}
      {error && <span className="text-sm text-rose-500">{error}</span>}
    </label>
  );
}

export default function ContactForm() {
  const [state, action, pending] = useActionState<ContactState, FormData>(sendMessage, { status: "idle" });
  // When the form appeared in the browser, for the bot check.
  const started = useRef<HTMLInputElement>(null);
  useEffect(() => {
    if (started.current) started.current.value = String(Date.now());
  }, []);

  if (state.status === "sent") {
    return (
      <div className="flex min-h-[20rem] flex-col items-center justify-center text-center">
        <div className="font-serif text-[2rem] leading-tight">Thanks, it&apos;s on its way.</div>
        <p className="mt-2 text-muted">I&apos;ll write back to the address you gave.</p>
      </div>
    );
  }

  return (
    <form action={action} className="flex flex-col gap-5" noValidate>
      <Field label="Name" error={state.errors?.name}>
          <input name="name" autoComplete="name" required defaultValue={state.fields?.name} className={FIELD} placeholder="Your name" />
        </Field>
        <Field label="Email" error={state.errors?.email}>
          <input name="email" type="email" autoComplete="email" required defaultValue={state.fields?.email} className={FIELD} placeholder="you@example.com" />
        </Field>
      <Field label="Message" error={state.errors?.message}>
        <textarea name="message" required rows={6} defaultValue={state.fields?.message} className={`${FIELD} resize-y`} placeholder="An idea, a bug, a palette you'd like to see…" />
      </Field>

      {/* For bots only: hidden from people and screen readers. */}
      <input name="website" tabIndex={-1} autoComplete="off" aria-hidden className="absolute -left-[9999px] h-px w-px opacity-0" />
      <input ref={started} type="hidden" name="started" />

      <div className="flex flex-wrap items-center gap-4">
        <button
          type="submit"
          disabled={pending}
          className="rounded-full bg-ink px-6 py-3 text-sm font-semibold text-paper transition-[transform,opacity] active:scale-[0.97] disabled:opacity-60"
        >
          {pending ? "Sending…" : "Send message"}
        </button>
        {state.message && <p role="alert" className="text-sm text-rose-500">{state.message}</p>}
      </div>
    </form>
  );
}
