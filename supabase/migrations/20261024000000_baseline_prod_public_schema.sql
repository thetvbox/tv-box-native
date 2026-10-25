


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


ALTER SCHEMA "public" OWNER TO "pg_database_owner";


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE OR REPLACE FUNCTION "public"."notify_on_follow"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  insert into public.notifications (user_id, actor_id, actor_username, type)
  select new.followed_id, new.follower_id, u.username, 'follow'
  from public.users u
  where u.id = new.follower_id;
  return new;
end;
$$;


ALTER FUNCTION "public"."notify_on_follow"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."notify_on_show_finished"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  watched_count integer;
  already_notified boolean;
begin
  if new.show_total_episodes is null or new.show_total_episodes <= 0 then
    return new;
  end if;

  select count(*) into watched_count
  from public.episode_watched
  where user_id = new.user_id and show_id = new.show_id;

  if watched_count < new.show_total_episodes then
    return new;
  end if;

  select exists(
    select 1 from public.notifications
    where actor_id = new.user_id and show_id = new.show_id and type = 'show_finished'
  ) into already_notified;

  if already_notified then
    return new;
  end if;

  insert into public.notifications (user_id, actor_id, actor_username, type, show_id, show_name, show_poster_path, episode_count)
  select f.follower_id, new.user_id, u.username, 'show_finished', new.show_id, new.show_name, new.show_poster_path, new.show_total_episodes
  from public.follows f
  join public.users u on u.id = new.user_id
  where f.followed_id = new.user_id
    and f.follower_id <> new.user_id;

  return new;
end;
$$;


ALTER FUNCTION "public"."notify_on_show_finished"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."notify_on_show_rating"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  insert into public.notifications (user_id, actor_id, actor_username, type, show_id, show_name, show_poster_path, rating)
  select f.follower_id, new.user_id, u.username, 'show_rated', new.show_id, new.show_name, new.show_poster_path, new.rating
  from public.follows f
  join public.users u on u.id = new.user_id
  where f.followed_id = new.user_id
    and f.follower_id <> new.user_id;
  return new;
end;
$$;


ALTER FUNCTION "public"."notify_on_show_rating"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."send_push_on_notification"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  perform net.http_post(
    url := 'https://fuitioxkdagmfnvpteys.supabase.co/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZ1aXRpb3hrZGFnbWZudnB0ZXlzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODY2NjA3ODQsImV4cCI6MjEwMjIzNjc4NH0.OPlHAM7fcfyX5Qu5wnEBD-A0ZSf74WqwPdSrDqocG9E'
    ),
    body := to_jsonb(new)
  );
  return new;
end;
$$;


ALTER FUNCTION "public"."send_push_on_notification"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."episode_ratings" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "season_number" integer NOT NULL,
    "episode_number" integer NOT NULL,
    "episode_name" "text",
    "rating" numeric(2,1) NOT NULL,
    "rated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "episode_ratings_rating_check" CHECK ((("rating" >= 0.5) AND ("rating" <= (5)::numeric)))
);


ALTER TABLE "public"."episode_ratings" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."episode_watched" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "show_total_episodes" integer,
    "season_number" integer NOT NULL,
    "episode_number" integer NOT NULL,
    "episode_name" "text",
    "watched_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "watched_at_unknown" boolean DEFAULT false NOT NULL,
    "runtime_minutes" integer,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."episode_watched" OWNER TO "postgres";


CREATE OR REPLACE VIEW "public"."episode_watched_show_summary" WITH ("security_invoker"='true') AS
 SELECT "user_id",
    "show_id",
    ("array_agg"("show_name" ORDER BY "watched_at" DESC))[1] AS "show_name",
    ("array_agg"("show_poster_path" ORDER BY "watched_at" DESC))[1] AS "show_poster_path",
    ("count"(*))::integer AS "watched_count",
    "max"("show_total_episodes") AS "total_episodes",
    "max"("watched_at") AS "last_watched_at",
    "bool_and"("watched_at_unknown") AS "last_watched_at_unknown",
    (COALESCE("sum"("runtime_minutes"), (0)::bigint))::integer AS "runtime_minutes_sum"
   FROM "public"."episode_watched"
  GROUP BY "user_id", "show_id";


ALTER VIEW "public"."episode_watched_show_summary" OWNER TO "postgres";


CREATE OR REPLACE VIEW "public"."episode_watched_undated_summary" WITH ("security_invoker"='true') AS
 SELECT "user_id",
    "show_id",
    ("array_agg"("show_name"))[1] AS "show_name",
    ("array_agg"("show_poster_path"))[1] AS "show_poster_path",
    ("count"(*))::integer AS "episode_count",
    "array_agg"(DISTINCT "season_number" ORDER BY "season_number") AS "seasons",
        CASE
            WHEN ("count"(*) = 1) THEN "min"("season_number")
            ELSE NULL::integer
        END AS "sole_season_number",
        CASE
            WHEN ("count"(*) = 1) THEN "min"("episode_number")
            ELSE NULL::integer
        END AS "sole_episode_number",
    "max"("created_at") AS "added_at"
   FROM "public"."episode_watched"
  WHERE ("watched_at_unknown" = true)
  GROUP BY "user_id", "show_id";


ALTER VIEW "public"."episode_watched_undated_summary" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."expo_push_tokens" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "token" "text" NOT NULL,
    "platform" "text" DEFAULT 'ios'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "last_used_at" timestamp with time zone
);


ALTER TABLE "public"."expo_push_tokens" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."follows" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "follower_id" "uuid" NOT NULL,
    "followed_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "follows_check" CHECK (("follower_id" <> "followed_id"))
);


ALTER TABLE "public"."follows" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."notifications" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "actor_id" "uuid" NOT NULL,
    "actor_username" "text" NOT NULL,
    "type" "text" NOT NULL,
    "show_id" integer,
    "show_name" "text",
    "show_poster_path" "text",
    "rating" numeric,
    "episode_count" integer,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "seen_at" timestamp with time zone,
    CONSTRAINT "notifications_type_check" CHECK (("type" = ANY (ARRAY['follow'::"text", 'show_finished'::"text", 'show_rated'::"text"])))
);


ALTER TABLE "public"."notifications" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."personal_access_tokens" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "token_hash" "text" NOT NULL,
    "label" "text" DEFAULT 'Shortcuts'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "last_used_at" timestamp with time zone
);


ALTER TABLE "public"."personal_access_tokens" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."push_subscriptions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "endpoint" "text" NOT NULL,
    "p256dh" "text" NOT NULL,
    "auth" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."push_subscriptions" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."season_ratings" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "season_number" integer NOT NULL,
    "season_name" "text",
    "rating" numeric(2,1) NOT NULL,
    "rated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "season_ratings_rating_check" CHECK ((("rating" >= 0.5) AND ("rating" <= (5)::numeric)))
);


ALTER TABLE "public"."season_ratings" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_dropped" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "dropped_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_dropped" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_list_items" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "list_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "added_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_list_items" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_lists" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_lists" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_ratings" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "rating" numeric(2,1) NOT NULL,
    "rated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "show_ratings_rating_check" CHECK ((("rating" >= 0.5) AND ("rating" <= (5)::numeric)))
);


ALTER TABLE "public"."show_ratings" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_rewatches" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "rewatched_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_rewatches" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_started" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "show_total_episodes" integer,
    "started_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_started" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_streaming_overrides" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "show_id" integer NOT NULL,
    "provider_id" integer,
    "provider_name" "text" NOT NULL,
    "provider_logo_path" "text",
    "updated_by" "uuid",
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_streaming_overrides" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."show_watching_dismissed" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "dismissed_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."show_watching_dismissed" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."users" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "email" "text" NOT NULL,
    "username" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "notifications_seen_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "auth_user_id" "uuid",
    "full_name" "text",
    "preferred_name" "text"
);


ALTER TABLE "public"."users" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."watchlist" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "show_id" integer NOT NULL,
    "show_name" "text" NOT NULL,
    "show_poster_path" "text",
    "added_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."watchlist" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."webauthn_challenges" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "challenge" "text" NOT NULL,
    "type" "text" NOT NULL,
    "expires_at" timestamp with time zone NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "webauthn_challenges_type_check" CHECK (("type" = ANY (ARRAY['registration'::"text", 'authentication'::"text"])))
);


ALTER TABLE "public"."webauthn_challenges" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."webauthn_credentials" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "credential_id" "text" NOT NULL,
    "public_key" "text" NOT NULL,
    "counter" bigint DEFAULT 0 NOT NULL,
    "device_type" "text",
    "backed_up" boolean DEFAULT false NOT NULL,
    "transports" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "last_used_at" timestamp with time zone
);


ALTER TABLE "public"."webauthn_credentials" OWNER TO "postgres";


ALTER TABLE ONLY "public"."episode_ratings"
    ADD CONSTRAINT "episode_ratings_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."episode_ratings"
    ADD CONSTRAINT "episode_ratings_user_id_show_id_season_number_episode_numbe_key" UNIQUE ("user_id", "show_id", "season_number", "episode_number");



ALTER TABLE ONLY "public"."episode_watched"
    ADD CONSTRAINT "episode_watched_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."episode_watched"
    ADD CONSTRAINT "episode_watched_user_id_show_id_season_number_episode_numbe_key" UNIQUE ("user_id", "show_id", "season_number", "episode_number");



ALTER TABLE ONLY "public"."expo_push_tokens"
    ADD CONSTRAINT "expo_push_tokens_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."expo_push_tokens"
    ADD CONSTRAINT "expo_push_tokens_token_key" UNIQUE ("token");



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_follower_id_followed_id_key" UNIQUE ("follower_id", "followed_id");



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."personal_access_tokens"
    ADD CONSTRAINT "personal_access_tokens_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."personal_access_tokens"
    ADD CONSTRAINT "personal_access_tokens_token_hash_key" UNIQUE ("token_hash");



ALTER TABLE ONLY "public"."push_subscriptions"
    ADD CONSTRAINT "push_subscriptions_endpoint_key" UNIQUE ("endpoint");



ALTER TABLE ONLY "public"."push_subscriptions"
    ADD CONSTRAINT "push_subscriptions_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."season_ratings"
    ADD CONSTRAINT "season_ratings_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."season_ratings"
    ADD CONSTRAINT "season_ratings_user_id_show_id_season_number_key" UNIQUE ("user_id", "show_id", "season_number");



ALTER TABLE ONLY "public"."show_dropped"
    ADD CONSTRAINT "show_dropped_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_dropped"
    ADD CONSTRAINT "show_dropped_user_id_show_id_key" UNIQUE ("user_id", "show_id");



ALTER TABLE ONLY "public"."show_list_items"
    ADD CONSTRAINT "show_list_items_list_id_show_id_key" UNIQUE ("list_id", "show_id");



ALTER TABLE ONLY "public"."show_list_items"
    ADD CONSTRAINT "show_list_items_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_lists"
    ADD CONSTRAINT "show_lists_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_ratings"
    ADD CONSTRAINT "show_ratings_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_ratings"
    ADD CONSTRAINT "show_ratings_user_id_show_id_key" UNIQUE ("user_id", "show_id");



ALTER TABLE ONLY "public"."show_rewatches"
    ADD CONSTRAINT "show_rewatches_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_started"
    ADD CONSTRAINT "show_started_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_started"
    ADD CONSTRAINT "show_started_user_id_show_id_key" UNIQUE ("user_id", "show_id");



ALTER TABLE ONLY "public"."show_streaming_overrides"
    ADD CONSTRAINT "show_streaming_overrides_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_streaming_overrides"
    ADD CONSTRAINT "show_streaming_overrides_show_id_key" UNIQUE ("show_id");



ALTER TABLE ONLY "public"."show_watching_dismissed"
    ADD CONSTRAINT "show_watching_dismissed_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."show_watching_dismissed"
    ADD CONSTRAINT "show_watching_dismissed_user_id_show_id_key" UNIQUE ("user_id", "show_id");



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_auth_user_id_key" UNIQUE ("auth_user_id");



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_email_key" UNIQUE ("email");



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_username_key" UNIQUE ("username");



ALTER TABLE ONLY "public"."watchlist"
    ADD CONSTRAINT "watchlist_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."watchlist"
    ADD CONSTRAINT "watchlist_user_id_show_id_key" UNIQUE ("user_id", "show_id");



ALTER TABLE ONLY "public"."webauthn_challenges"
    ADD CONSTRAINT "webauthn_challenges_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."webauthn_credentials"
    ADD CONSTRAINT "webauthn_credentials_credential_id_key" UNIQUE ("credential_id");



ALTER TABLE ONLY "public"."webauthn_credentials"
    ADD CONSTRAINT "webauthn_credentials_pkey" PRIMARY KEY ("id");



CREATE INDEX "episode_ratings_rated_at_idx" ON "public"."episode_ratings" USING "btree" ("user_id", "rated_at" DESC);



CREATE INDEX "episode_ratings_user_id_idx" ON "public"."episode_ratings" USING "btree" ("user_id");



CREATE INDEX "episode_ratings_user_show_idx" ON "public"."episode_ratings" USING "btree" ("user_id", "show_id");



CREATE INDEX "episode_watched_user_id_idx" ON "public"."episode_watched" USING "btree" ("user_id");



CREATE INDEX "episode_watched_user_show_idx" ON "public"."episode_watched" USING "btree" ("user_id", "show_id");



CREATE INDEX "episode_watched_watched_at_idx" ON "public"."episode_watched" USING "btree" ("user_id", "watched_at" DESC);



CREATE INDEX "expo_push_tokens_user_id_idx" ON "public"."expo_push_tokens" USING "btree" ("user_id");



CREATE INDEX "follows_followed_id_idx" ON "public"."follows" USING "btree" ("followed_id", "created_at" DESC);



CREATE INDEX "follows_follower_id_idx" ON "public"."follows" USING "btree" ("follower_id");



CREATE INDEX "notifications_actor_id_idx" ON "public"."notifications" USING "btree" ("actor_id");



CREATE INDEX "notifications_user_created_idx" ON "public"."notifications" USING "btree" ("user_id", "created_at" DESC);



CREATE INDEX "notifications_user_unseen_idx" ON "public"."notifications" USING "btree" ("user_id") WHERE ("seen_at" IS NULL);



CREATE INDEX "personal_access_tokens_user_id_idx" ON "public"."personal_access_tokens" USING "btree" ("user_id");



CREATE INDEX "push_subscriptions_user_id_idx" ON "public"."push_subscriptions" USING "btree" ("user_id");



CREATE INDEX "season_ratings_user_id_idx" ON "public"."season_ratings" USING "btree" ("user_id");



CREATE INDEX "season_ratings_user_show_idx" ON "public"."season_ratings" USING "btree" ("user_id", "show_id");



CREATE INDEX "show_dropped_user_id_idx" ON "public"."show_dropped" USING "btree" ("user_id");



CREATE INDEX "show_list_items_list_id_idx" ON "public"."show_list_items" USING "btree" ("list_id");



CREATE INDEX "show_lists_user_id_idx" ON "public"."show_lists" USING "btree" ("user_id");



CREATE INDEX "show_ratings_rated_at_idx" ON "public"."show_ratings" USING "btree" ("user_id", "rated_at" DESC);



CREATE INDEX "show_ratings_user_id_idx" ON "public"."show_ratings" USING "btree" ("user_id");



CREATE INDEX "show_rewatches_user_id_idx" ON "public"."show_rewatches" USING "btree" ("user_id");



CREATE INDEX "show_rewatches_user_show_idx" ON "public"."show_rewatches" USING "btree" ("user_id", "show_id");



CREATE INDEX "show_started_user_id_idx" ON "public"."show_started" USING "btree" ("user_id");



CREATE INDEX "show_streaming_overrides_updated_by_idx" ON "public"."show_streaming_overrides" USING "btree" ("updated_by");



CREATE INDEX "show_watching_dismissed_user_id_idx" ON "public"."show_watching_dismissed" USING "btree" ("user_id");



CREATE INDEX "users_auth_user_id_idx" ON "public"."users" USING "btree" ("auth_user_id");



CREATE INDEX "watchlist_added_at_idx" ON "public"."watchlist" USING "btree" ("user_id", "added_at" DESC);



CREATE INDEX "watchlist_user_id_idx" ON "public"."watchlist" USING "btree" ("user_id");



CREATE INDEX "webauthn_challenges_user_id_type_idx" ON "public"."webauthn_challenges" USING "btree" ("user_id", "type");



CREATE INDEX "webauthn_credentials_user_id_idx" ON "public"."webauthn_credentials" USING "btree" ("user_id");



CREATE OR REPLACE TRIGGER "trg_notify_on_follow" AFTER INSERT ON "public"."follows" FOR EACH ROW EXECUTE FUNCTION "public"."notify_on_follow"();



CREATE OR REPLACE TRIGGER "trg_notify_on_show_finished" AFTER INSERT OR UPDATE ON "public"."episode_watched" FOR EACH ROW EXECUTE FUNCTION "public"."notify_on_show_finished"();



CREATE OR REPLACE TRIGGER "trg_notify_on_show_rating" AFTER INSERT ON "public"."show_ratings" FOR EACH ROW EXECUTE FUNCTION "public"."notify_on_show_rating"();



CREATE OR REPLACE TRIGGER "trg_send_push_on_notification" AFTER INSERT ON "public"."notifications" FOR EACH ROW EXECUTE FUNCTION "public"."send_push_on_notification"();



ALTER TABLE ONLY "public"."episode_ratings"
    ADD CONSTRAINT "episode_ratings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."episode_watched"
    ADD CONSTRAINT "episode_watched_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."expo_push_tokens"
    ADD CONSTRAINT "expo_push_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_followed_id_fkey" FOREIGN KEY ("followed_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."follows"
    ADD CONSTRAINT "follows_follower_id_fkey" FOREIGN KEY ("follower_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."personal_access_tokens"
    ADD CONSTRAINT "personal_access_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."push_subscriptions"
    ADD CONSTRAINT "push_subscriptions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."season_ratings"
    ADD CONSTRAINT "season_ratings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_dropped"
    ADD CONSTRAINT "show_dropped_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_list_items"
    ADD CONSTRAINT "show_list_items_list_id_fkey" FOREIGN KEY ("list_id") REFERENCES "public"."show_lists"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_lists"
    ADD CONSTRAINT "show_lists_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_ratings"
    ADD CONSTRAINT "show_ratings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_rewatches"
    ADD CONSTRAINT "show_rewatches_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_started"
    ADD CONSTRAINT "show_started_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."show_streaming_overrides"
    ADD CONSTRAINT "show_streaming_overrides_updated_by_fkey" FOREIGN KEY ("updated_by") REFERENCES "public"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."show_watching_dismissed"
    ADD CONSTRAINT "show_watching_dismissed_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."users"
    ADD CONSTRAINT "users_auth_user_id_fkey" FOREIGN KEY ("auth_user_id") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."watchlist"
    ADD CONSTRAINT "watchlist_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."webauthn_challenges"
    ADD CONSTRAINT "webauthn_challenges_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."webauthn_credentials"
    ADD CONSTRAINT "webauthn_credentials_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE CASCADE;



CREATE POLICY "Anyone can create a personal access token" ON "public"."personal_access_tokens" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can delete dismissed now-watching" ON "public"."show_watching_dismissed" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete dropped shows" ON "public"."show_dropped" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete expo push tokens" ON "public"."expo_push_tokens" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete follows" ON "public"."follows" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete list items" ON "public"."show_list_items" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete lists" ON "public"."show_lists" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete notifications" ON "public"."notifications" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete personal access tokens" ON "public"."personal_access_tokens" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete push_subscriptions" ON "public"."push_subscriptions" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete ratings" ON "public"."episode_ratings" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete rewatches" ON "public"."show_rewatches" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete season ratings" ON "public"."season_ratings" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete show ratings" ON "public"."show_ratings" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete started shows" ON "public"."show_started" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete streaming overrides" ON "public"."show_streaming_overrides" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete watched episodes" ON "public"."episode_watched" FOR DELETE USING (true);



CREATE POLICY "Anyone can delete watchlist" ON "public"."watchlist" FOR DELETE USING (true);



CREATE POLICY "Anyone can insert dismissed now-watching" ON "public"."show_watching_dismissed" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert dropped shows" ON "public"."show_dropped" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert expo push tokens" ON "public"."expo_push_tokens" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert follows" ON "public"."follows" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert list items" ON "public"."show_list_items" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert lists" ON "public"."show_lists" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert notifications" ON "public"."notifications" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert push_subscriptions" ON "public"."push_subscriptions" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert ratings" ON "public"."episode_ratings" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert rewatches" ON "public"."show_rewatches" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert season ratings" ON "public"."season_ratings" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert show ratings" ON "public"."show_ratings" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert started shows" ON "public"."show_started" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert streaming overrides" ON "public"."show_streaming_overrides" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert watched episodes" ON "public"."episode_watched" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can insert watchlist" ON "public"."watchlist" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can read dismissed now-watching" ON "public"."show_watching_dismissed" FOR SELECT USING (true);



CREATE POLICY "Anyone can read dropped shows" ON "public"."show_dropped" FOR SELECT USING (true);



CREATE POLICY "Anyone can read expo push tokens" ON "public"."expo_push_tokens" FOR SELECT USING (true);



CREATE POLICY "Anyone can read follows" ON "public"."follows" FOR SELECT USING (true);



CREATE POLICY "Anyone can read list items" ON "public"."show_list_items" FOR SELECT USING (true);



CREATE POLICY "Anyone can read lists" ON "public"."show_lists" FOR SELECT USING (true);



CREATE POLICY "Anyone can read notifications" ON "public"."notifications" FOR SELECT USING (true);



CREATE POLICY "Anyone can read personal access tokens" ON "public"."personal_access_tokens" FOR SELECT USING (true);



CREATE POLICY "Anyone can read push_subscriptions" ON "public"."push_subscriptions" FOR SELECT USING (true);



CREATE POLICY "Anyone can read ratings" ON "public"."episode_ratings" FOR SELECT USING (true);



CREATE POLICY "Anyone can read rewatches" ON "public"."show_rewatches" FOR SELECT USING (true);



CREATE POLICY "Anyone can read season ratings" ON "public"."season_ratings" FOR SELECT USING (true);



CREATE POLICY "Anyone can read show ratings" ON "public"."show_ratings" FOR SELECT USING (true);



CREATE POLICY "Anyone can read started shows" ON "public"."show_started" FOR SELECT USING (true);



CREATE POLICY "Anyone can read streaming overrides" ON "public"."show_streaming_overrides" FOR SELECT USING (true);



CREATE POLICY "Anyone can read users" ON "public"."users" FOR SELECT USING (true);



CREATE POLICY "Anyone can read watched episodes" ON "public"."episode_watched" FOR SELECT USING (true);



CREATE POLICY "Anyone can read watchlist" ON "public"."watchlist" FOR SELECT USING (true);



CREATE POLICY "Anyone can register a user" ON "public"."users" FOR INSERT WITH CHECK (true);



CREATE POLICY "Anyone can update expo push tokens" ON "public"."expo_push_tokens" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update lists" ON "public"."show_lists" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update notifications" ON "public"."notifications" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update push_subscriptions" ON "public"."push_subscriptions" FOR UPDATE USING (true);



CREATE POLICY "Anyone can update ratings" ON "public"."episode_ratings" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update season ratings" ON "public"."season_ratings" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update show ratings" ON "public"."show_ratings" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update streaming overrides" ON "public"."show_streaming_overrides" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Anyone can update watched episodes" ON "public"."episode_watched" FOR UPDATE USING (true) WITH CHECK (true);



CREATE POLICY "Users can update their own row" ON "public"."users" FOR UPDATE USING (("auth_user_id" = "auth"."uid"())) WITH CHECK (("auth_user_id" = "auth"."uid"()));



ALTER TABLE "public"."episode_ratings" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."episode_watched" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."expo_push_tokens" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."follows" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."notifications" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."personal_access_tokens" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."push_subscriptions" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."season_ratings" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_dropped" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_list_items" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_lists" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_ratings" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_rewatches" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_started" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_streaming_overrides" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."show_watching_dismissed" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."users" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."watchlist" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."webauthn_challenges" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."webauthn_credentials" ENABLE ROW LEVEL SECURITY;


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";



REVOKE ALL ON FUNCTION "public"."notify_on_follow"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."notify_on_follow"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."notify_on_show_finished"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."notify_on_show_finished"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."notify_on_show_rating"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."notify_on_show_rating"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."send_push_on_notification"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."send_push_on_notification"() TO "service_role";



GRANT ALL ON TABLE "public"."episode_ratings" TO "anon";
GRANT ALL ON TABLE "public"."episode_ratings" TO "authenticated";
GRANT ALL ON TABLE "public"."episode_ratings" TO "service_role";



GRANT ALL ON TABLE "public"."episode_watched" TO "anon";
GRANT ALL ON TABLE "public"."episode_watched" TO "authenticated";
GRANT ALL ON TABLE "public"."episode_watched" TO "service_role";



GRANT ALL ON TABLE "public"."episode_watched_show_summary" TO "anon";
GRANT ALL ON TABLE "public"."episode_watched_show_summary" TO "authenticated";
GRANT ALL ON TABLE "public"."episode_watched_show_summary" TO "service_role";



GRANT ALL ON TABLE "public"."episode_watched_undated_summary" TO "anon";
GRANT ALL ON TABLE "public"."episode_watched_undated_summary" TO "authenticated";
GRANT ALL ON TABLE "public"."episode_watched_undated_summary" TO "service_role";



GRANT ALL ON TABLE "public"."expo_push_tokens" TO "anon";
GRANT ALL ON TABLE "public"."expo_push_tokens" TO "authenticated";
GRANT ALL ON TABLE "public"."expo_push_tokens" TO "service_role";



GRANT ALL ON TABLE "public"."follows" TO "anon";
GRANT ALL ON TABLE "public"."follows" TO "authenticated";
GRANT ALL ON TABLE "public"."follows" TO "service_role";



GRANT ALL ON TABLE "public"."notifications" TO "anon";
GRANT ALL ON TABLE "public"."notifications" TO "authenticated";
GRANT ALL ON TABLE "public"."notifications" TO "service_role";



GRANT ALL ON TABLE "public"."personal_access_tokens" TO "anon";
GRANT ALL ON TABLE "public"."personal_access_tokens" TO "authenticated";
GRANT ALL ON TABLE "public"."personal_access_tokens" TO "service_role";



GRANT ALL ON TABLE "public"."push_subscriptions" TO "anon";
GRANT ALL ON TABLE "public"."push_subscriptions" TO "authenticated";
GRANT ALL ON TABLE "public"."push_subscriptions" TO "service_role";



GRANT ALL ON TABLE "public"."season_ratings" TO "anon";
GRANT ALL ON TABLE "public"."season_ratings" TO "authenticated";
GRANT ALL ON TABLE "public"."season_ratings" TO "service_role";



GRANT ALL ON TABLE "public"."show_dropped" TO "anon";
GRANT ALL ON TABLE "public"."show_dropped" TO "authenticated";
GRANT ALL ON TABLE "public"."show_dropped" TO "service_role";



GRANT ALL ON TABLE "public"."show_list_items" TO "anon";
GRANT ALL ON TABLE "public"."show_list_items" TO "authenticated";
GRANT ALL ON TABLE "public"."show_list_items" TO "service_role";



GRANT ALL ON TABLE "public"."show_lists" TO "anon";
GRANT ALL ON TABLE "public"."show_lists" TO "authenticated";
GRANT ALL ON TABLE "public"."show_lists" TO "service_role";



GRANT ALL ON TABLE "public"."show_ratings" TO "anon";
GRANT ALL ON TABLE "public"."show_ratings" TO "authenticated";
GRANT ALL ON TABLE "public"."show_ratings" TO "service_role";



GRANT ALL ON TABLE "public"."show_rewatches" TO "anon";
GRANT ALL ON TABLE "public"."show_rewatches" TO "authenticated";
GRANT ALL ON TABLE "public"."show_rewatches" TO "service_role";



GRANT ALL ON TABLE "public"."show_started" TO "anon";
GRANT ALL ON TABLE "public"."show_started" TO "authenticated";
GRANT ALL ON TABLE "public"."show_started" TO "service_role";



GRANT ALL ON TABLE "public"."show_streaming_overrides" TO "anon";
GRANT ALL ON TABLE "public"."show_streaming_overrides" TO "authenticated";
GRANT ALL ON TABLE "public"."show_streaming_overrides" TO "service_role";



GRANT ALL ON TABLE "public"."show_watching_dismissed" TO "anon";
GRANT ALL ON TABLE "public"."show_watching_dismissed" TO "authenticated";
GRANT ALL ON TABLE "public"."show_watching_dismissed" TO "service_role";



GRANT ALL ON TABLE "public"."users" TO "anon";
GRANT ALL ON TABLE "public"."users" TO "authenticated";
GRANT ALL ON TABLE "public"."users" TO "service_role";



GRANT ALL ON TABLE "public"."watchlist" TO "anon";
GRANT ALL ON TABLE "public"."watchlist" TO "authenticated";
GRANT ALL ON TABLE "public"."watchlist" TO "service_role";



GRANT ALL ON TABLE "public"."webauthn_challenges" TO "anon";
GRANT ALL ON TABLE "public"."webauthn_challenges" TO "authenticated";
GRANT ALL ON TABLE "public"."webauthn_challenges" TO "service_role";



GRANT ALL ON TABLE "public"."webauthn_credentials" TO "anon";
GRANT ALL ON TABLE "public"."webauthn_credentials" TO "authenticated";
GRANT ALL ON TABLE "public"."webauthn_credentials" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";







