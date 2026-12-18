import 'package:shelf/shelf.dart';

// Boje su iste kao u frontend/lib/theme/colors.dart.
const _style = '''
<style>
  body { margin: 0; padding: 16px; font-family: Barlow, sans-serif;
         background: #ECEFF0; color: #17191B; }
  main { max-width: 360px; margin: 48px auto; padding: 32px 24px;
         background: #FFFFFF; border-radius: 16px; text-align: center; }
  h1 { margin: 0; font-size: 40px; }
  input, button { box-sizing: border-box; width: 100%; height: 56px;
                  margin-top: 12px; border-radius: 12px; font: inherit; }
  input { padding: 0 16px; border: 1px solid #858B90; }
  button { border: 0; background: #FFC82C; font-weight: bold; cursor: pointer; }
</style>
''';

const resetPasswordForm = '''
<form method="post">
  <input type="password" name="password" placeholder="Nova lozinka"
         minlength="8" maxlength="128" required>
  <button>Sačuvaj</button>
</form>
''';

Response htmlResponse(String content, {int statusCode = 200}) => Response(
  statusCode,
  body:
      '''
<!doctype html>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Lostly</title>
$_style
<main>
  <h1>Lostly</h1>
  <p>Nova lozinka</p>
  $content
</main>
''',
  headers: {
    'content-type': 'text/html; charset=utf-8',
    // The page has the reset token in its URL: don't leak, cache or frame it.
    'content-security-policy':
        "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; "
        "frame-ancestors 'none'",
    'referrer-policy': 'no-referrer',
    'x-frame-options': 'DENY',
  },
);
