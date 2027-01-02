# UML

## Komponenten

```mermaid
flowchart LR
  Browser --> web & rest
  Clients["Excel, Skripte, KI"] --> odata & mcp & rest
  subgraph Präsentation
    zugang["http: Zugang"]
    web; rest; odata; mcp; webview; cli
  end
  web & rest & odata & mcp -.->|geschützt durch| zugang
  web & rest & odata & mcp & cli --> UC["ports/usecases"]
  zugang --> UC
  UC --- App["application/usecases"]
  App --> Domain["domain"]
  App --> DP["ports: repositories, gateways, services"]
  DP --- Persistenz["persistence: SQLite, Datei, Memory"]
  DP --- Yahoo["infrastructure/clients: Yahoo"]
  DP --- Sicherheit["infrastructure/security: scrypt, JWT"]
```

## Klassen: Benutzer

```mermaid
classDiagram
  class Benutzer { name; rolle; aktiv; kennwortHash; sitzung; schluesselHash; erstellt }
  class Anmeldung { <<interface>> anmelden(); abmelden(); mitToken(); mitSchluessel() }
  class Konto { <<interface>> kennwortAendern(); schluesselErzeugen(); schluesselLoeschen() }
  class Benutzerverwaltung { <<interface>> alle(); anlegen(); rolleSetzen(); aktivSetzen(); kennwortSetzen(); loeschen() }
  class BenutzerRepository { <<interface>> }
  class TokenDienst { <<interface>> }
  class KennwortHasher { <<interface>> }
  Anmeldung <|.. Anmelden
  Konto <|.. Anmelden
  Benutzerverwaltung <|.. BenutzerVerwalten
  Anmelden --> Anmeldebremse
  Anmelden --> TokenDienst
  Anmelden --> KennwortHasher
  Anmelden --> BenutzerRepository
  BenutzerVerwalten --> KennwortHasher
  BenutzerVerwalten --> BenutzerRepository
  TokenDienst <|.. JwtDienst
  KennwortHasher <|.. ScryptHasher
  BenutzerRepository <|.. SqliteBenutzer
  BenutzerRepository <|.. MemoryBenutzer
  MemoryBenutzer <|-- DateiBenutzer
  BenutzerRepository ..> Benutzer
```

## Klassen: Kurse

```mermaid
classDiagram
  class KursPflege { <<interface>> }
  class KursAuswertung { <<interface>> }
  class Watchlist { <<interface>> }
  class KursRepository { <<interface>> }
  class KursQuelle { <<interface>> }
  KursPflege <|.. KursePflegen
  KursAuswertung <|.. KurseAuswerten
  Watchlist <|.. WatchlistPflegen
  KursePflegen --> KursRepository
  KursePflegen --> KursQuelle
  KurseAuswerten --> KursRepository
  WatchlistPflegen --> KursRepository
  KursRepository <|.. SqliteKurse
  KursRepository <|.. MemoryKurse
  MemoryKurse <|-- DateiKurse
  KursQuelle <|.. Yahoo
```
