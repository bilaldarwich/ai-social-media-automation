from pathlib import Path
import os, subprocess, tempfile, unittest
ROOT=Path(__file__).resolve().parents[1]
class SocialOS(unittest.TestCase):
 def probe(self,mode):
  with tempfile.TemporaryDirectory() as p:
   d=Path(p)/'docker'; d.write_text('''#!/usr/bin/env bash
case "$1 $2" in
 "inspect -f") if [[ "$PROBE_MODE" = stopped ]]; then echo exited; else echo running; fi;;
 "exec -i") cat >/dev/null; [[ "$PROBE_MODE" != port_down ]];;
 "exec postiz") if [[ "$PROBE_MODE" = fallback ]]; then exit 1; elif [[ "$PROBE_MODE" = missing ]]; then echo '[]'; else echo '[{"name":"backend","pm2_env":{"status":"online"}},{"name":"frontend","pm2_env":{"status":"online"}},{"name":"orchestrator","pm2_env":{"status":"online"}}]'; fi;;
 "top postiz") if [[ "$PROBE_MODE" = fallback ]]; then printf '%s\n' './dist/apps/backend/src/main.js' './dist/apps/orchestrator/src/main.js' 'next-server'; fi;;
 *) exit 19;;
esac
'''); d.chmod(0o700)
   return subprocess.run(['bash',str(ROOT/'scripts/postiz-probe.sh')],env={**os.environ,'PATH':p+':'+os.environ['PATH'],'PROBE_MODE':mode},capture_output=True).returncode
 def test_healthy(self): self.assertEqual(self.probe('healthy'),0)
 def test_fallback(self): self.assertEqual(self.probe('fallback'),0)
 def test_missing_process(self): self.assertNotEqual(self.probe('missing'),0)
 def test_stopped(self): self.assertNotEqual(self.probe('stopped'),0)
 def test_unreachable_port(self): self.assertNotEqual(self.probe('port_down'),0)
