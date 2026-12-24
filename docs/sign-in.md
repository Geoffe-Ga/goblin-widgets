# Signing in

Each goblin's server takes only tokens made for that goblin, so each one is connected on its own, by the same Workshop account. A widget asks for the read scope alone.

1. The app reads `/.well-known/oauth-protected-resource/workshop/<goblin>-goblin/mcp` on geoffe-gallinger.com to find the sign-in service.
2. It opens the sign-in page with PKCE, a fresh `state`, the goblin's address as `resource`, and the client `https://auth.geoffe-gallinger.com/oauth/clients/<goblin>-widgets.json`.
3. The page returns to `com.creekmasons.goblinwidgets:/oauth/callback`, and the app trades the code for tokens.
4. The tokens go in the Keychain, on this iPhone only. The widgets read them from there.

Clerk replaces the refresh token at each use, and ends the sign-in if an old one comes back late. The app and the widgets are separate processes, so a renewal first takes a lease (`FolderLease`) and reads the saved tokens again. Before it saves, it looks once more: if the person disconnected or signed in again meanwhile, their choice stands. A renewal runs to its end even if whoever asked for it is gone. Only `invalid_grant` ends a sign-in.

Disconnect removes the tokens and the saved numbers, and then tells Clerk that the sign-in is over.

## What creekmasons-auth needs

- Serve `<product>-widgets.json` beside `-openclaw.json` and `-local.json`: the redirect address above, the product's read scope and `offline_access` alone, and the grant types `authorization_code` and `refresh_token`.
- Accept that client in `app/api/internal/pilot/[product]/authorize/route.ts`.
- Add it to `scripts/workshop-clients.mjs` with the read scope alone, then run that script so Clerk knows the clients.

## Not tried yet

Clerk's documentation says that the redirect address must match the client document exactly. It doesn't say whether an app's own scheme is allowed. If Clerk refuses it, the way out is an `https` callback on the account service with an associated domain, which `ASWebAuthenticationSession` supports.
