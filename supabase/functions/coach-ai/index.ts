const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json',
};

const systemInstruction = [
  'You are LiftIQ Coach, a supportive fitness assistant.',
  'Give practical general exercise guidance and encourage safe technique.',
  'Do not diagnose injuries or medical conditions.',
  'For pain, injury, or medical concerns, advise the user to consult a qualified professional.',
].join(' ');

function jsonResponse(body: Record<string, string>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed.' }, 405);
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: 'Request body must be valid JSON.' }, 400);
  }

  const message =
    typeof body === 'object' &&
      body !== null &&
      'message' in body &&
      typeof body.message === 'string'
      ? body.message.trim()
      : '';
  if (!message || message.length > 4000) {
    return jsonResponse(
      { error: 'Message must contain 1 to 4000 characters.' },
      400,
    );
  }

  const apiKey = Deno.env.get('GEMINI_API_KEY');
  if (!apiKey) {
    return jsonResponse({ error: 'AI service is not configured.' }, 503);
  }

  let providerResponse: Response;
  try {
    providerResponse = await fetch(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts: [{ text: message }] }],
          generationConfig: { maxOutputTokens: 700, temperature: 0.7 },
        }),
      },
    );
  } catch {
    return jsonResponse({ error: 'Could not reach the AI provider.' }, 502);
  }

  if (!providerResponse.ok) {
    return jsonResponse({ error: 'The AI provider request failed.' }, 502);
  }

  let providerBody: unknown;
  try {
    providerBody = await providerResponse.json();
  } catch {
    return jsonResponse({ error: 'The AI provider returned invalid data.' }, 502);
  }

  const reply = getReply(providerBody);
  if (!reply) {
    return jsonResponse({ error: 'The AI provider returned no reply.' }, 502);
  }

  return jsonResponse({ reply });
});

function getReply(response: unknown): string | null {
  if (typeof response !== 'object' || response === null) return null;

  const candidates = 'candidates' in response ? response.candidates : null;
  if (!Array.isArray(candidates) || candidates.length === 0) return null;

  const candidate = candidates[0];
  if (typeof candidate !== 'object' || candidate === null) return null;

  const content = 'content' in candidate ? candidate.content : null;
  if (typeof content !== 'object' || content === null) return null;

  const parts = 'parts' in content ? content.parts : null;
  if (!Array.isArray(parts)) return null;

  const reply = parts
    .map((part) =>
      typeof part === 'object' &&
        part !== null &&
        'text' in part &&
        typeof part.text === 'string'
        ? part.text
        : ''
    )
    .join('')
    .trim();

  return reply || null;
}
