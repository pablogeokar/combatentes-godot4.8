CREATE TABLE "formations" (
	"user_id" uuid NOT NULL,
	"name" text NOT NULL,
	"cells" jsonb NOT NULL
);
--> statement-breakpoint
ALTER TABLE "formations" ADD CONSTRAINT "formations_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "formations_user_name_idx" ON "formations" USING btree ("user_id","name");