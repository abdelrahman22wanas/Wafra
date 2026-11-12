-- portal_has_permission is an internal helper used by security-definer portal
-- functions. It is not a client RPC: it must not be callable by anon,
-- authenticated or service_role, even at aal2. Only the function owner (SQL)
-- may execute it.
--
-- portal_require_permission calls it from a security-definer function, so
-- removing the client grants does not affect the portal RPCs.

revoke execute on function public.portal_has_permission(text)
  from public, anon, authenticated, service_role;
