// Cloudflare Worker — Groq API proxy
// The GROQ_API_KEY secret is stored in Cloudflare (never sent to the browser).
// Deploy: wrangler deploy
// Set key: wrangler secret put GROQ_API_KEY

const ALLOWED_ORIGINS = [
  'https://aimaps-fe446.firebaseapp.com',
  'https://aimaps-fe446.web.app',
];

function corsHeaders(origin) {
  const allowed = ALLOWED_ORIGINS.includes(origin) ? origin : ALLOWED_ORIGINS[0];
  return {
    'Access-Control-Allow-Origin': allowed,
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Vary': 'Origin',
  };
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get('Origin') ?? '';
    const cors = corsHeaders(origin);

    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: cors });
    }

    if (request.method !== 'POST') {
      return json({ error: 'POST only' }, 405, cors);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return json({ error: 'Invalid JSON body' }, 400, cors);
    }

    const { messages, temperature, maxTokens } = body;

    if (!Array.isArray(messages) || messages.length === 0) {
      return json({ error: 'messages must be a non-empty array' }, 400, cors);
    }

    let groqRes;
    try {
      groqRes = await fetch('https://api.groq.com/openai/v1/chat/completions', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${env.GROQ_API_KEY}`,
        },
        body: JSON.stringify({
          model: 'llama-3.3-70b-versatile',
          messages,
          temperature: temperature ?? 0.1,
          max_tokens: maxTokens ?? 2000,
        }),
      });
    } catch (e) {
      return json({ error: `Network error: ${e.message}` }, 502, cors);
    }

    if (!groqRes.ok) {
      const text = await groqRes.text();
      return json({ error: `Groq ${groqRes.status}: ${text}` }, groqRes.status, cors);
    }

    const data = await groqRes.json();
    return json({ content: data.choices[0].message.content }, 200, cors);
  },
};

function json(data, status = 200, cors = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}
