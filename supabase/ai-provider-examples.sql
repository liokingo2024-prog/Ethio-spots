-- Optional examples. Run once after the multi-provider migration.
-- These rows start disabled. Edit the model IDs, add the matching Vault
-- secrets and enable the rows you want in the Table Editor.
-- The existing row 1 remains unchanged. No API keys belong in this SQL.
insert into public.ethio_ai_settings
  (provider, task, priority, model, base_url, secret_name, enabled)
values
  ('gemini', 'explore', 10, 'gemini-2.5-flash',
   'https://generativelanguage.googleapis.com/v1beta', 'ethio_ai_key_gemini', false),
  ('anthropic', 'owner', 10, 'replace-with-claude-model-id',
   'https://api.anthropic.com/v1', 'ethio_ai_key_claude', false),
  ('openai', 'draft', 10, 'gpt-4o-mini',
   'https://api.openai.com/v1', 'ethio_ai_key_drafts', false),
  ('openai', 'all', 200, 'replace-with-openrouter-model-id',
   'https://openrouter.ai/api/v1', 'ethio_ai_key_openrouter', false);
