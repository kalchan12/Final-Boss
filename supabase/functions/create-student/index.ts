// Final Boss — Edge Function: create-student
// Code-only until Supabase project is created and linked.
// Security rules (SECURITY.md):
// - Verifies caller JWT and confirms caller has profiles.role === 'mentor'.
// - Uses SUPABASE_SERVICE_ROLE_KEY strictly on the server.
// - Validates email, 8+ char password, display_name, nickname, and grade.
// - Creates auth user + profiles + student_settings + streaks atomically (rolls back auth user on DB failure).

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

interface CreateStudentPayload {
  email?: unknown;
  password?: unknown;
  display_name?: unknown;
  nickname?: unknown;
  grade?: unknown;
  timezone?: unknown;
  exam_date?: unknown;
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed.' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return jsonResponse({ error: 'Server environment is not configured.' }, 500);
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return jsonResponse({ error: 'Missing authorization token.' }, 401);
  }

  // Verify the caller using the caller's JWT.
  const callerClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const {
    data: { user: caller },
    error: callerError,
  } = await callerClient.auth.getUser();

  if (callerError || !caller) {
    return jsonResponse({ error: 'Invalid or expired session.' }, 401);
  }

  // Admin client (service_role) stays strictly on the server.
  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // Confirm caller is a mentor in public.profiles.
  const { data: callerProfile, error: profileError } = await adminClient
    .from('profiles')
    .select('id, role')
    .eq('id', caller.id)
    .maybeSingle();

  if (profileError || !callerProfile || callerProfile.role !== 'mentor') {
    return jsonResponse({ error: 'Only mentors can create student accounts.' }, 403);
  }

  let payload: CreateStudentPayload;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: 'Invalid JSON body.' }, 400);
  }

  const email = typeof payload.email === 'string' ? payload.email.trim().toLowerCase() : '';
  const password = typeof payload.password === 'string' ? payload.password : '';
  const displayName =
    typeof payload.display_name === 'string' ? payload.display_name.trim() : '';
  const nickname =
    typeof payload.nickname === 'string' ? payload.nickname.trim() : '';
  const grade =
    typeof payload.grade === 'number' && Number.isInteger(payload.grade)
      ? payload.grade
      : 11;
  const timezone =
    typeof payload.timezone === 'string' && payload.timezone.trim().length > 0
      ? payload.timezone.trim()
      : 'Africa/Addis_Ababa';
  const examDate =
    typeof payload.exam_date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(payload.exam_date)
      ? payload.exam_date
      : null;

  if (!email || !email.includes('@') || !email.includes('.')) {
    return jsonResponse({ error: 'A valid student email is required.' }, 400);
  }
  if (password.length < 8) {
    return jsonResponse({ error: 'Password must be at least 8 characters.' }, 400);
  }
  if (displayName.length < 2 || displayName.length > 60) {
    return jsonResponse({ error: 'Display name must be 2-60 characters.' }, 400);
  }
  if (nickname.length < 2 || nickname.length > 24) {
    return jsonResponse({ error: 'Nickname must be 2-24 characters.' }, 400);
  }
  if (grade < 1 || grade > 12) {
    return jsonResponse({ error: 'Grade must be between 1 and 12.' }, 400);
  }

  const { data: createdAuth, error: createUserError } =
    await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });

  if (createUserError || !createdAuth.user) {
    const msg = createUserError?.message?.toLowerCase().includes('already')
      ? 'An account with that email already exists.'
      : 'Could not create student auth account.';
    return jsonResponse({ error: msg }, 400);
  }

  const studentId = createdAuth.user.id;

  // Roll back auth user if any database insert fails.
  const rollbackAuthUser = async () => {
    await adminClient.auth.admin.deleteUser(studentId);
  };

  const { error: insertProfileError } = await adminClient.from('profiles').insert({
    id: studentId,
    role: 'student',
    display_name: displayName,
    nickname,
    avatar_key: 'default',
    mentor_id: caller.id,
    timezone,
  });

  if (insertProfileError) {
    await rollbackAuthUser();
    const isDuplicateNickname = insertProfileError.code === '23505';
    return jsonResponse(
      {
        error: isDuplicateNickname
          ? 'That nickname is already taken. Choose another one.'
          : 'Could not create student profile.',
      },
      400,
    );
  }

  const { error: insertSettingsError } = await adminClient
    .from('student_settings')
    .insert({
      student_id: studentId,
      grade,
      exam_date: examDate,
      weekly_submission_target: 3,
    });

  if (insertSettingsError) {
    await rollbackAuthUser();
    return jsonResponse({ error: 'Could not initialize student settings.' }, 500);
  }

  const { error: insertStreakError } = await adminClient.from('streaks').insert({
    student_id: studentId,
    current_streak: 0,
    longest_streak: 0,
    freezes: 0,
  });

  if (insertStreakError) {
    await rollbackAuthUser();
    return jsonResponse({ error: 'Could not initialize student streak.' }, 500);
  }

  return jsonResponse(
    {
      student: {
        id: studentId,
        display_name: displayName,
        nickname,
        avatar_key: 'default',
        timezone,
        grade,
        exam_date: examDate,
      },
    },
    201,
  );
});
