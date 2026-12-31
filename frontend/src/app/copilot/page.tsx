"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, LoadingState, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { copilotApi, type CopilotChatMsg, type CopilotConversation } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";
import type { LanguageCode } from "@/types/guardx";

const QUICK_PROMPTS = ["First-aid guide", "Earthquake drill", "Best safe route advice", "SOS readiness checklist"];

function CopilotContent() {
  const { language, setLanguage, setSosModalOpen, showToast } = useGuardX();
  const [conversations, setConversations] = useState<CopilotConversation[]>([]);
  const [activeConvId, setActiveConvId] = useState<string | null>(null);
  const [messages, setMessages] = useState<CopilotChatMsg[]>([]);
  const [input, setInput] = useState("");
  const [sending, setSending] = useState(false);
  const [loading, setLoading] = useState(true);

  const loadConversations = useCallback(async () => {
    setLoading(true);
    try {
      const list = await copilotApi.listConversations();
      setConversations(list);
      if (list.length > 0 && !activeConvId) {
        setActiveConvId(list[0].id);
        const msgs = await copilotApi.getMessages(list[0].id);
        setMessages(msgs);
      }
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to load conversations.");
    } finally {
      setLoading(false);
    }
  }, [activeConvId, showToast]);

  useEffect(() => {
    loadConversations();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const openConversation = async (id: string) => {
    setActiveConvId(id);
    const msgs = await copilotApi.getMessages(id);
    setMessages(msgs);
  };

  const handleDeleteConv = async (id: string) => {
    await copilotApi.deleteConversation(id);
    setConversations((prev) => prev.filter((c) => c.id !== id));
    if (activeConvId === id) {
      setActiveConvId(null);
      setMessages([]);
    }
    showToast("Conversation deleted.");
  };

  const sendMessage = async (text: string) => {
    const trimmed = text.trim();
    if (!trimmed) return;
    setSending(true);
    setInput("");
    try {
      const res = await copilotApi.chat({
        message: trimmed,
        language,
        conversation_id: activeConvId,
      });
      if (!activeConvId) {
        setActiveConvId(res.conversation_id);
        const list = await copilotApi.listConversations();
        setConversations(list);
      }
      setMessages((prev) => [...prev, res.user_message, res.assistant_message]);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to send message.");
    } finally {
      setSending(false);
    }
  };

  if (loading) return <LoadingState label="Loading GuardX Copilot history..." />;

  return (
    <div className="grid grid-cols-1 lg:grid-cols-12 gap-4">
      {/* Conversation Sidebar */}
      <Card className="lg:col-span-3 space-y-3 h-fit">
        <div className="flex items-center justify-between">
          <h2 className="font-title text-title-md">History</h2>
          <button
            type="button"
            onClick={() => {
              setActiveConvId(null);
              setMessages([]);
            }}
            className="text-label-sm font-label text-electric-cyan hover:underline"
          >
            + New
          </button>
        </div>
        {conversations.length === 0 ? (
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            No conversations saved yet.
          </p>
        ) : (
          <div className="space-y-1.5">
            {conversations.map((c) => (
              <div
                key={c.id}
                className={`flex items-center justify-between gap-2 rounded-md px-2.5 py-2 text-body-sm border ${
                  activeConvId === c.id
                    ? "border-electric-cyan bg-electric-cyan/10"
                    : "border-transparent hover:bg-light-surface-container dark:hover:bg-dark-surface-container"
                }`}
              >
                <button type="button" onClick={() => openConversation(c.id)} className="text-left truncate flex-1">
                  {c.title}
                </button>
                <button
                  type="button"
                  onClick={() => handleDeleteConv(c.id)}
                  className="text-light-on-surface-variant hover:text-emergency shrink-0"
                  aria-label="Delete conversation"
                >
                  <Icon name="delete" className="text-[15px]" />
                </button>
              </div>
            ))}
          </div>
        )}
      </Card>

      {/* Active Chat Panel */}
      <div className="lg:col-span-9 flex flex-col gap-3 min-h-[540px]">
        <div className="flex items-center justify-between gap-3">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-violet-accent/20 border border-violet-accent/40 flex items-center justify-center">
              <Icon name="smart_toy" className="text-[22px] text-violet-accent" />
            </div>
            <div>
              <h1 className="font-headline text-title-lg">GuardX Copilot</h1>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Contextual safety assistant · Groq / Gemini ready with transparent fallback
              </p>
            </div>
          </div>
          <div className="flex items-center gap-2">
            <select
              value={language}
              onChange={(e) => setLanguage(e.target.value as LanguageCode)}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low px-2.5 py-1.5 font-mono text-label-sm"
            >
              <option value="en">EN</option>
              <option value="hi">HI</option>
              <option value="te">TE</option>
              <option value="ur">UR</option>
            </select>
            <button
              type="button"
              onClick={() => setSosModalOpen(true)}
              className="px-3.5 py-1.5 rounded-full bg-emergency text-white font-label text-label-sm"
            >
              SOS
            </button>
          </div>
        </div>

        <Card className="flex-1 overflow-y-auto space-y-4 max-h-[420px]">
          {messages.length === 0 ? (
            <EmptyState
              icon="smart_toy"
              title="Start a GuardX Copilot session"
              description="Ask about route safety precautions, first aid, earthquake/flood drills, or SOS readiness. Messages are persisted under your account."
            />
          ) : (
            messages.map((m) => (
              <div key={m.id} className={`flex flex-col gap-1 ${m.sender === "user" ? "items-end" : "items-start"}`}>
                <div
                  className={`max-w-[85%] rounded-2xl px-4 py-3 text-body-md space-y-2 ${
                    m.sender === "user"
                      ? "bg-light-secondary-container dark:bg-dark-secondary-container"
                      : "border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container"
                  }`}
                >
                  <p>{m.content}</p>
                  {m.sender === "assistant" ? (
                    <div className="flex flex-wrap items-center gap-2 pt-1">
                      <StatusPill
                        label={m.metadata?.used_fallback ? "FALLBACK (NO LLM KEY)" : `LIVE · ${m.provider.toUpperCase()}`}
                        tone={m.metadata?.used_fallback ? "caution" : "safe"}
                      />
                    </div>
                  ) : null}
                </div>
                <span className="text-[11px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant px-1">
                  {m.sender === "user" ? "You" : "Copilot"} · {new Date(m.created_at).toLocaleTimeString()}
                </span>
              </div>
            ))
          )}
          {sending ? <StatusPill label="Generating response..." tone="violet" icon="psychology" /> : null}
        </Card>

        <div className="flex flex-wrap gap-2">
          {QUICK_PROMPTS.map((qp) => (
            <button
              key={qp}
              type="button"
              onClick={() => sendMessage(qp)}
              className="px-3 py-1.5 rounded-full border border-light-outline-variant dark:border-dark-outline-variant text-body-sm hover:border-electric-cyan"
            >
              {qp}
            </button>
          ))}
        </div>

        <form
          onSubmit={(e) => {
            e.preventDefault();
            sendMessage(input);
          }}
          className="flex items-center gap-2"
        >
          <input
            type="text"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Ask GuardX Copilot..."
            className="flex-1 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-4 py-3 text-body-md focus:outline-none focus:border-electric-cyan"
          />
          <button
            type="submit"
            disabled={sending}
            className="w-11 h-11 rounded-full bg-electric-cyan text-midnight-navy flex items-center justify-center hover:opacity-90 disabled:opacity-50"
            aria-label="Send message"
          >
            <Icon name="send" className="text-[20px]" />
          </button>
        </form>
      </div>
    </div>
  );
}

export default function GuardXCopilotPage() {
  return (
    <AuthGate title="Sign in to use GuardX Copilot" description="Conversations are saved privately under your account with contextual safety awareness.">
      <CopilotContent />
    </AuthGate>
  );
}
