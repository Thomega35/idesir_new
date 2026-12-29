import importlib.util
from pathlib import Path
import unittest
from unittest import mock


script = Path(__file__).resolve().parents[1] / "scripts" / "test-isolated.py"
spec = importlib.util.spec_from_file_location("test_isolated", script)
checks = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checks)


def fixture():
    network = {"Name": "idesir_private", "Internal": True, "IPAM": {"Config": [{"Subnet": "172.20.0.0/16"}]}}
    containers = {}
    for service in checks.SERVICES:
        containers[service] = {
            "Config": {"Labels": {"com.docker.compose.project": "idesir", "com.docker.compose.service": service}},
            "State": {"Status": "running"},
            "HostConfig": {"PortBindings": {}},
            "NetworkSettings": {"Networks": {"idesir_private": {"IPAddress": "172.20.0.2"}}},
        }
    return network, containers


class IsolationTest(unittest.TestCase):
    def test_accepts_isolated_services(self):
        network, containers = fixture()
        self.assertEqual(len(checks.validated_services(network, containers)), len(checks.SERVICES))

    def test_rejects_external_network(self):
        network, containers = fixture()
        containers["wordpress"]["NetworkSettings"]["Networks"]["traefik-net"] = {"IPAddress": "172.21.0.2"}
        with self.assertRaises(ValueError):
            checks.validated_services(network, containers)

    def test_rejects_published_port(self):
        network, containers = fixture()
        containers["wordpress"]["HostConfig"]["PortBindings"] = {"80/tcp": [{"HostPort": "8080"}]}
        with self.assertRaises(ValueError):
            checks.validated_services(network, containers)

    def test_rejects_address_outside_network(self):
        network, containers = fixture()
        containers["wordpress"]["NetworkSettings"]["Networks"]["idesir_private"]["IPAddress"] = "192.168.1.1"
        with self.assertRaises(ValueError):
            checks.validated_services(network, containers)

    def test_does_not_follow_redirects(self):
        self.assertIsNone(checks.NoRedirect().redirect_request(None, None, 302, "", {}, "https://example.com"))

    def test_helloasso_rejects_an_unmodified_copy(self):
        result = mock.Mock(stdout="Contrôles réussis : modifications possibles.\n")
        with mock.patch.object(checks.subprocess, "run", return_value=result) as run:
            with self.assertRaises(ValueError):
                checks.check_helloasso()
        self.assertIn("IDESIR_APPLY=0", run.call_args.args[0])

    def test_helloasso_reports_php_failure(self):
        error = checks.subprocess.CalledProcessError(1, ["docker"])
        with mock.patch.object(checks.subprocess, "run", side_effect=error):
            with self.assertRaisesRegex(ValueError, "Vérification HelloAsso échouée"):
                checks.check_helloasso()


if __name__ == "__main__":
    unittest.main()
