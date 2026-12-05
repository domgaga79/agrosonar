"""Testes de leitura da API. Requer a carga regional [DEMO] e suas tarifas."""

from decimal import Decimal
import json
import math
from pathlib import Path
import unittest
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import urlopen


BASE = "https://api.agroradar.org"
LAPA = "Bom Jesus da Lapa/BA"
AMARGOSA = "Amargosa/BA"


def consultar(caminho, **parametros):
    url = BASE + caminho + ("?" + urlencode(parametros) if parametros else "")
    try:
        with urlopen(url, timeout=10) as resposta:
            return resposta.status, json.load(resposta)
    except HTTPError as erro:
        with erro:
            return erro.code, json.load(erro)


def distancia(a, b):
    lat1, lon1 = a
    lat2, lon2 = b
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2)
    return 12742 * math.asin(math.sqrt(min(1.0, h)))


class CatalogoDemoTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        status, dados = consultar("/api/v1/ofertas", produto="[DEMO]", limite=100)
        if status != 200 or not isinstance(dados, list):
            raise RuntimeError(f"Falha ao carregar o catálogo: HTTP {status}")
        cls.ofertas = dados
        caminho = Path(__file__).resolve().parents[2] / "assets" / "municipios.tsv"
        with caminho.open(encoding="utf-8") as arquivo:
            cls.coordenadas = {}
            for linha in arquivo:
                municipio, latitude, longitude = linha.strip().split("\t")
                cls.coordenadas[municipio] = tuple(map(math.radians, (float(latitude), float(longitude))))

    def cotar(self, origem, quantidade, modalidade="entrega", destino=None):
        oferta = next(o for o in self.ofertas if o["municipio"] == origem)
        return consultar(f"/api/v1/ofertas/{oferta['id']}/cotacao",
                         quantidade=quantidade, modalidade=modalidade,
                         municipio=destino or origem)

    def test_api_pronta(self):
        status, resultado = consultar("/health/ready")
        self.assertEqual(status, 200)
        self.assertEqual(resultado["database"], "connected")
        self.assertGreaterEqual(resultado["schemaVersion"], 4)

    def test_catalogo_demo(self):
        self.assertEqual(len(self.ofertas), 20)
        self.assertEqual(len({o["id"] for o in self.ofertas}), 20)
        self.assertTrue(all(
            o["produto"].startswith("[DEMO]") and o["organizacao"] == "AgroSonar · Demonstração"
            for o in self.ofertas
        ))

    def test_distancias_sonar(self):
        for origem, esperados in ((LAPA, (2, 3)), (AMARGOSA, (3, 17))):
            for raio, esperado in zip((20, 50), esperados):
                with self.subTest(origem=origem, raio=raio):
                    total = sum(distancia(self.coordenadas[origem], self.coordenadas[o["municipio"]]) <= raio
                                for o in self.ofertas)
                    self.assertEqual(total, esperado)

    def test_retirada(self):
        for cidade, total in ((LAPA, 1335), (AMARGOSA, 1500)):
            with self.subTest(cidade=cidade):
                status, resultado = self.cotar(cidade, 5, "retirada")
                self.assertEqual(status, 200)
                self.assertTrue(resultado["disponivel"])
                self.assertEqual(resultado["freteCentavos"], 0)
                self.assertEqual(resultado["totalCentavos"], total)

    def test_entrega_com_frete(self):
        for cidade, quantidade, mercadoria in ((LAPA, 8, 2136), (AMARGOSA, 7, 2100)):
            with self.subTest(cidade=cidade):
                status, resultado = self.cotar(cidade, quantidade)
                self.assertEqual(status, 200)
                self.assertTrue(resultado["disponivel"])
                self.assertEqual(resultado["mercadoriaCentavos"], mercadoria)
                self.assertEqual(resultado["freteCentavos"], 800)
                self.assertEqual(resultado["totalCentavos"], mercadoria + 800)

    def test_pedido_minimo(self):
        for cidade in (LAPA, AMARGOSA):
            with self.subTest(cidade=cidade):
                status, resultado = self.cotar(cidade, 5)
                self.assertEqual(status, 200)
                self.assertFalse(resultado["disponivel"])
                self.assertEqual(resultado["motivo"], "pedido_minimo")
                self.assertEqual(resultado["pedidoMinimoCentavos"], 2000)

    def test_destino_fora_da_cobertura(self):
        for cidade in (LAPA, AMARGOSA):
            with self.subTest(cidade=cidade):
                status, resultado = self.cotar(cidade, 8, destino="Sítio do Mato/BA")
                self.assertEqual(status, 200)
                self.assertFalse(resultado["disponivel"])
                self.assertEqual(resultado["motivo"], "sem_cobertura")
                self.assertTrue(resultado["permiteRetirada"])

    def test_quantidade_acima_do_estoque(self):
        for oferta in self.ofertas:
            if oferta["municipio"] in (LAPA, AMARGOSA):
                with self.subTest(cidade=oferta["municipio"]):
                    quantidade = Decimal(str(oferta["quantidade"])) + 1
                    status, _ = self.cotar(oferta["municipio"], quantidade, "retirada")
                    self.assertEqual(status, 409)


if __name__ == "__main__":
    unittest.main(verbosity=2)
