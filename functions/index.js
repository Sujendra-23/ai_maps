const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");

const groqApiKey = defineSecret("GROQ_API_KEY");

// Single callable that proxies any request to the Groq chat completions API.
// The API key lives in Google Secret Manager — it never reaches the client.
exports.callGroq = onCall(
  {
    secrets: [groqApiKey],
    timeoutSeconds: 60,
    memory: "256MiB",
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "You must be signed in to use this function.");
    }

    const { messages, temperature, maxTokens } = request.data;

    if (!Array.isArray(messages) || messages.length === 0) {
      throw new HttpsError("invalid-argument", "messages must be a non-empty array");
    }

    let response;
    try {
      response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${groqApiKey.value()}`,
        },
        body: JSON.stringify({
          model: "llama-3.3-70b-versatile",
          messages,
          temperature: temperature ?? 0.1,
          max_tokens: maxTokens ?? 2000,
        }),
      });
    } catch (e) {
      throw new HttpsError("unavailable", `Network error reaching Groq: ${e.message}`);
    }

    if (!response.ok) {
      const body = await response.text();
      if (response.status === 401) {
        throw new HttpsError("unauthenticated", "Groq API key is invalid or expired");
      }
      throw new HttpsError("internal", `Groq returned ${response.status}: ${body}`);
    }

    const data = await response.json();
    return { content: data.choices[0].message.content };
  },
);
