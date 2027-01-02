module uim.myapp.ports.gateways.kurs_quelle;
import uim.myapp.domain.types.kurs;

interface KursQuelle { Kurs[] holen(string symbol, string von); } /// von: JJJJ-MM-TT
