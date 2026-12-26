# Security

Please don't open a public issue for a security problem. Report it privately instead, through **Report a vulnerability** on this repository's Security tab, or by email to ravipatitarunkumar@gmail.com.

Include what you found, how to reproduce it, and what it could expose. You'll get a reply within a few days, and a fix is made before anything is made public.

Never commit keys, tokens, or passwords. Real keys live in `tv-box-native/Core/Secrets.swift`, which git ignores. Secret scanning and push protection are on, and a push that contains a known secret is rejected.
