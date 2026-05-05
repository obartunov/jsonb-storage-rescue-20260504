# Clean toastapi-only patch series

This subdirectory contains the toastapi qualified-name fix split
into two clean patches that apply against an unmodified upstream
Postgres Pro toastapi tree (i.e. the toastapi archive as shipped
by Postgres Pro, before any of our work).

```
0001-toastapi-qualified-name-fix.patch
   Modifies contrib/toastapi/toastapi_internals.c
            contrib/toastapi/sql/toastapi.sql
            contrib/toastapi/expected/toastapi.out
   Pure modify; no new files.

0002-jsonb_toaster_lite-nondefault-schema-smoke.patch
   Modifies contrib/jsonb_toaster_lite/Makefile         (+1 REGRESS)
   Adds    contrib/jsonb_toaster_lite/sql/jsonb_toaster_lite_nondefault_schema.sql
   Adds    contrib/jsonb_toaster_lite/expected/jsonb_toaster_lite_nondefault_schema.out
   Apply ONLY after M5.0b (../0001 + ../0002) is in place.
```

## Why two patches here, three in the parent

The parent `patches/` directory contains the original
`git format-patch` output with three commits:

```
0001-jsonb_toaster_lite-M5.0b-ship-…
0002-jsonb_toaster_lite-M5.0b-pre-commit-review-fixes…
0003-toastapi-support-toaster-lookup-in-non-default-…
```

Patch 0003 was committed when `contrib/toastapi/` was untracked
in the working branch.  As a result, `git format-patch` treats
the toastapi files as `new file mode 100644` additions instead
of pure modifications.  Apply against an empty
`contrib/toastapi/` directory and 0003 works; apply against the
upstream Postgres Pro toastapi archive and 0003 fails ("file
already exists").

The patches in this `toastapi-only/` directory are the same
substantive changes re-rendered against an upstream baseline:
toastapi modifications as modify-only, lite test as
modify+add-only.

## Application order (recommended)

```
1. Check out upstream PostgreSQL at base 8d829f5a020.
2. Apply Postgres Pro toastapi archive on top (provides
   contrib/toastapi/, contrib/bytea_toaster/, src/* core patches).
3. Apply ../0001 (M5.0b ship)
   ../0002 (M5.0b pre-commit fixes)
4. Apply  ./0001 (toastapi qualified-name fix, modify-only)
       ./0002 (lite non-default schema smoke)
```

After step 4, `make installcheck` against
contrib/{toastapi,bytea_toaster,jsonb_toaster_lite} should
produce 19/19 green.

## Verification

The toastapi-only/0001 patch was tested by applying to a fresh
copy of the upstream toastapi tree (`/tmp/full_companions/toastapi/`
in the development environment).  The result is byte-identical
to the committed `contrib/toastapi/` files in our HEAD.
