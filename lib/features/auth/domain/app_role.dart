/// Application role used for shell routing.
/// In Phase 0 this is stubbed locally; Phase 1 reads `profiles.role` from Supabase.
enum AppRole {
  none,
  student,
  mentor,
}
