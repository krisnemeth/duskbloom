"use server";

// The contact form: checks the message and emails it on through Resend.
// Nothing is stored.

export type ContactState = {
  status: "idle" | "sent" | "error";
  message?: string;
  fields?: { name: string; email: string; message: string };
  errors?: Partial<Record<"name" | "email" | "message", string>>;
};

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
// Faster than a person can fill it in: a bot.
const MIN_FILL_MS = 2500;

export async function sendMessage(_: ContactState, form: FormData): Promise<ContactState> {
  const fields = {
    name: String(form.get("name") ?? "").trim().slice(0, 120),
    email: String(form.get("email") ?? "").trim().slice(0, 200),
    message: String(form.get("message") ?? "").trim().slice(0, 5000),
  };

  const errors: ContactState["errors"] = {};
  if (!fields.name) errors.name = "Tell me your name.";
  if (!EMAIL.test(fields.email)) errors.email = "That email doesn't look right.";
  if (fields.message.length < 10) errors.message = "A few more words, please.";
  if (Object.keys(errors).length) return { status: "error", errors, fields };

  // Two quiet bot checks: a field people can't see, and the time taken.
  // Bots get a "sent" so they've nothing to learn from.
  const started = Number(form.get("started"));
  if (form.get("website") || !started || Date.now() - started < MIN_FILL_MS) {
    return { status: "sent" };
  }

  const key = process.env.RESEND_API_KEY;
  const to = process.env.CONTACT_TO;
  if (!key || !to) {
    console.error("Contact form: RESEND_API_KEY or CONTACT_TO isn't set");
    return { status: "error", message: "The form isn't set up yet. Reach me on GitHub instead.", fields };
  }

  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      from: process.env.CONTACT_FROM || "Lull <onboarding@resend.dev>",
      to: [to],
      reply_to: fields.email,
      subject: `Lull: message from ${fields.name}`,
      text: `${fields.message}\n\n${fields.name} <${fields.email}>`,
    }),
  });
  if (!res.ok) {
    console.error("Contact form: Resend answered", res.status, await res.text());
    return { status: "error", message: "That didn't go through. Try again in a moment.", fields };
  }
  return { status: "sent" };
}
