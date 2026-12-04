using DailyChessPuzzleApi.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations;

[DbContext(typeof(ApplicationDbContext))]
[Migration("20261203110000_FenceTokenVersionCache")]
public sealed class FenceTokenVersionCache : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            CREATE FUNCTION checkrix_drain_token_version_cache_v1()
            RETURNS trigger
            LANGUAGE plpgsql
            SET search_path = pg_catalog
            AS $fence$
            BEGIN
                PERFORM pg_sleep(1.0);
                RETURN NULL;
            END;
            $fence$;

            -- The statement already holds the conflicting locks when this fires.
            -- Waiting once per statement also bounds the delay of bulk revocations.
            CREATE TRIGGER checkrix_token_version_cache_fence_v1
                AFTER UPDATE OF "TokenVersion" OR DELETE OR TRUNCATE ON "Users"
                FOR EACH STATEMENT
                EXECUTE FUNCTION checkrix_drain_token_version_cache_v1();
            ALTER TABLE "Users" ENABLE ALWAYS TRIGGER checkrix_token_version_cache_fence_v1;
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            LOCK TABLE "Users" IN ACCESS EXCLUSIVE MODE;
            SELECT pg_catalog.pg_sleep(1.0);
            DROP TRIGGER checkrix_token_version_cache_fence_v1 ON "Users";
            DROP FUNCTION checkrix_drain_token_version_cache_v1();
            """);
    }
}
