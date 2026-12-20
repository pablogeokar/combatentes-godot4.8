CREATE TYPE "public"."end_reason" AS ENUM('flag', 'no_moves', 'resign', 'abandon');--> statement-breakpoint
CREATE TYPE "public"."match_status" AS ENUM('setup', 'playing', 'finished', 'abandoned');--> statement-breakpoint
CREATE TYPE "public"."move_outcome" AS ENUM('move', 'attacker_wins', 'defender_wins', 'tie');--> statement-breakpoint
CREATE TYPE "public"."team" AS ENUM('blue', 'red');--> statement-breakpoint
CREATE TYPE "public"."winner" AS ENUM('blue', 'red', 'draw');--> statement-breakpoint
CREATE TABLE "matches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"status" "match_status" DEFAULT 'setup' NOT NULL,
	"room_code" text,
	"blue_user_id" uuid,
	"red_user_id" uuid,
	"blue_setup" jsonb,
	"red_setup" jsonb,
	"winner" "winner",
	"end_reason" "end_reason",
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"started_at" timestamp with time zone,
	"finished_at" timestamp with time zone
);
--> statement-breakpoint
CREATE TABLE "moves" (
	"id" serial PRIMARY KEY NOT NULL,
	"match_id" uuid NOT NULL,
	"ply" integer NOT NULL,
	"team" "team" NOT NULL,
	"from_x" smallint NOT NULL,
	"from_y" smallint NOT NULL,
	"to_x" smallint NOT NULL,
	"to_y" smallint NOT NULL,
	"attacker_type" smallint NOT NULL,
	"defender_type" smallint,
	"outcome" "move_outcome" NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "users" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"username" text NOT NULL,
	"password_hash" text NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "matches" ADD CONSTRAINT "matches_blue_user_id_users_id_fk" FOREIGN KEY ("blue_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "matches" ADD CONSTRAINT "matches_red_user_id_users_id_fk" FOREIGN KEY ("red_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "moves" ADD CONSTRAINT "moves_match_id_matches_id_fk" FOREIGN KEY ("match_id") REFERENCES "public"."matches"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "matches_status_idx" ON "matches" USING btree ("status");--> statement-breakpoint
CREATE INDEX "matches_blue_idx" ON "matches" USING btree ("blue_user_id");--> statement-breakpoint
CREATE INDEX "matches_red_idx" ON "matches" USING btree ("red_user_id");--> statement-breakpoint
CREATE UNIQUE INDEX "moves_match_ply_idx" ON "moves" USING btree ("match_id","ply");--> statement-breakpoint
CREATE UNIQUE INDEX "users_username_idx" ON "users" USING btree ("username");