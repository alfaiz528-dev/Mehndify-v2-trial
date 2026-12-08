/**
 * Placeholder types. Once the schema in supabase/migrations is applied to
 * a real project, regenerate this file with:
 *
 *   npx supabase gen types typescript --project-id <your-project-id> > src/types/database.ts
 *
 * Everything in src/lib/supabase/*.ts is typed against `Database`, so the
 * rest of the app gets full autocomplete/type-safety once this is generated.
 */
export type Database = {
  public: {
    Tables: Record<string, { Row: Record<string, unknown> }>;
  };
};
