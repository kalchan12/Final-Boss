// Final Boss — Edge Function: manage-student
// Code-only until Supabase project is created and linked.
// Security rules (SECURITY.md sections 2 & 8):
// - Verifies caller JWT and confirms caller has profiles.role === 'mentor'.
// - Confirms target student belongs to caller (target.mentor_id === caller.id).
// - Uses SUPABASE_SERVICE_ROLE_KEY strictly on the server.
// - Supports:
//   - action: 'reset_password' (minimum 8 chars)
//   - action: 'delete_student' (removes storage objects in 'submissions/{student_id}/' + deletes auth user, cascading DB rows)

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

interface ManageStudentPayload {
  action?: unknown;
  student_id?: unknown;
  password?: unknown;
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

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

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: callerProfile, error: callerProfileError } = await adminClient
    .from('profiles')
    .select('id, role')
    .eq('id', caller.id)
    .maybeSingle();

  if (callerProfileError || !callerProfile || callerProfile.role !== 'mentor') {
    return jsonResponse({ error: 'Only mentors can manage student accounts.' }, 403);
  }

  let payload: ManageStudentPayload;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: 'Invalid JSON body.' }, 400);
  }

  const action = typeof payload.action === 'string' ? payload.action.trim() : '';
  const studentId = typeof payload.student_id === 'string' ? payload.student_id.trim() : '';

  if (!uuidPattern.test(studentId)) {
    return jsonResponse({ error: 'Valid student_id is required.' }, 400);
  }

  const { data: targetProfile, error: targetError } = await adminClient
    .from('profiles')
    .select('id, role, mentor_id')
    .eq('id', studentId)
    .maybeSingle();

  if (
    targetError ||
    !targetProfile ||
    targetProfile.role !== 'student' ||
    targetProfile.mentor_id !== caller.id
  ) {
    return jsonResponse({ error: 'Student not found for this mentor.' }, 404);
  }

  if (action === 'reset_password') {
    const password = typeof payload.password === 'string' ? payload.password : '';
    if (password.length < 8) {
      return jsonResponse({ error: 'Password must be at least 8 characters.' }, 400);
    }

    const { error: updateErr } = await adminClient.auth.admin.updateUserById(
      studentId,
      { password },
    );
    if (updateErr) {
      return jsonResponse({ error: 'Could not reset student password.' }, 500);
    }
    return jsonResponse({ ok: true });
  }

  if (action === 'delete_student') {
    // Delete all private submission photos in '{studentId}/' before deleting auth user.
    const pageSize = 100;
    for (let page = 0; page < 50; page++) {
      const { data: files, error: listErr } = await adminClient.storage
        .from('submissions')
        .list(studentId, { limit: pageSize, offset: 0 });

      if (listErr) {
        return jsonResponse({ error: 'Could not clean up student storage.' }, 500);
      }
      const paths = (files ?? [])
        .filter((f) => Boolean(f.name))
        .map((f) => `${studentId}/${f.name}`);
      if (paths.length === 0) break;

      const { error: removeErr } = await adminClient.storage
        .from('submissions')
        .remove(paths);
      if (removeErr) {
        return jsonResponse({ error: 'Could not delete student photos.' }, 500);
      }
      if (paths.length < pageSize) break;
    }

    const { error: deleteErr } = await adminClient.auth.admin.deleteUser(studentId);
    if (deleteErr) {
      return jsonResponse({ error: 'Could not delete student account.' }, 500);
    }
    return jsonResponse({ ok: true, deleted_student_id: studentId });
  }

  return jsonResponse({ error: 'Unsupported action.' }, 400);
});
