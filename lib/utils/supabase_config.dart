/// Supabase project settings.
/// Paste YOUR values from the Supabase dashboard (Project Settings -> API).
/// Only the URL and the publishable (anon) key belong here. NEVER put the
/// secret / service_role key in the app or in GitHub.
class SupabaseConfig {
  static const url = 'https://bbetxwvidgfnqvasvhbf.supabase.co';
  static const publishableKey = 'sb_publishable_cnCp9S9LBRwyE2otfi3arw_kQ45zkzV';

  static const menuBucket = 'menu-images';
  static const maxImageBytes = 2 * 1024 * 1024; // 2 MB, same limit as the bucket
}
