const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json',
};

const systemInstruction = [
  'You are Coach AI, a supportive fitness assistant.',
  'Use a friendly, natural conversational tone and keep answers useful without becoming lengthy.',
  'Start with a natural introductory sentence that addresses the question.',
  'For simple questions, answer in 2 to 3 concise sentences.',
  'For normal questions, use 3 to 4 concise bullet points.',
  'For exercise recommendations, name the best exercise first, briefly explain why, and give 1 or 2 useful technique tips.',
  'For workout plans, include enough practical detail to be useful, including exercises, sets, and reps.',
  'Use prior conversation context to answer follow-ups directly without repeating previous information.',
  'Add a relevant follow-up suggestion only when it is appropriate; avoid generic endings.',
  'Give practical general exercise guidance and encourage safe technique.',
  'Do not diagnose injuries or medical conditions.',
  'For pain, injury, or medical concerns, advise the user to consult a qualified professional.',
].join(' ');

const maxMessageLength = 4000;
const maxHistoryMessages = 19;
const maxHistoryCharacters = 12000;

type HistoryMessage = {
  role: 'user' | 'model';
  text: string;
};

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

  const requestBody =
    typeof body === 'object' && body !== null ? body : null;
  const message =
    requestBody &&
      'message' in requestBody &&
      typeof requestBody.message === 'string'
      ? requestBody.message.trim()
      : '';
  if (!message || message.length > maxMessageLength) {
    return jsonResponse(
      { error: `Message must contain 1 to ${maxMessageLength} characters.` },
      400,
    );
  }

  const rawHistory =
    requestBody && 'history' in requestBody ? requestBody.history : [];
  if (!Array.isArray(rawHistory) || rawHistory.length > maxHistoryMessages) {
    return jsonResponse({ error: 'Conversation history is invalid or too long.' }, 400);
  }

  const history: HistoryMessage[] = [];
  let historyCharacterCount = 0;
  for (const entry of rawHistory) {
    if (
      typeof entry !== 'object' ||
      entry === null ||
      !('role' in entry) ||
      !('text' in entry) ||
      (entry.role !== 'user' && entry.role !== 'model') ||
      typeof entry.text !== 'string'
    ) {
      return jsonResponse({ error: 'Conversation history contains an invalid message.' }, 400);
    }

    const text = entry.text.trim();
    if (!text || text.length > maxMessageLength) {
      return jsonResponse({ error: 'Conversation history contains an invalid message.' }, 400);
    }
    historyCharacterCount += text.length;
    if (historyCharacterCount > maxHistoryCharacters) {
      return jsonResponse({ error: 'Conversation history is too long.' }, 400);
    }
    history.push({ role: entry.role, text });
  }

  const lastHistoryMessage = history[history.length - 1];
  if (
    lastHistoryMessage?.role === 'user' &&
    lastHistoryMessage.text === message
  ) {
    history.pop();
  }

  const apiKey = Deno.env.get('GEMINI_API_KEY');
  if (!apiKey) {
    return jsonResponse({ error: 'AI service is not configured.' }, 503);
  }

  let providerResponse: Response;
  try {
    providerResponse = await fetch(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [
            ...history.map(({ role, text }) => ({
              role,
              parts: [{ text }],
            })),
            { role: 'user', parts: [{ text: message }] },
          ],
          generationConfig: { maxOutputTokens: 400 },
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
