# TP 27 - Test de charge & observabilité
(projet du TP 26 + loadtest + métriques Actuator + logs Resilience4j)

## 0) Démarrer et vérifier
  docker compose up -d --build
  docker compose ps                              (attendre "healthy")
  curl -s http://localhost:8082/actuator/health
  curl -s http://localhost:8081/actuator/health
  curl -s http://localhost:8083/actuator/health
  curl -s http://localhost:8084/actuator/health

## A) Données de test
  curl -X POST http://localhost:8081/api/books -H "Content-Type: application/json" \
       -d '{"title":"TP-Concurrency","author":"Demo","stock":10}'
  curl -s http://localhost:8081/api/books        -> noter BOOK_ID

## B) Sanity check
  curl -X POST http://localhost:8081/api/books/BOOK_ID/borrow     (stockLeft = 9)

## C) Charge (Linux / Mac / Git Bash / WSL)
  ./loadtest.sh BOOK_ID 50
  -> stock initial 10 : 9 succès (1 déjà emprunté en B), ~41 conflits 409, Other = 0

## D) Charge (Windows PowerShell)
  .\loadtest.ps1 -BookId BOOK_ID -Requests 50
  (si scripts bloqués : Set-ExecutionPolicy -Scope Process Bypass)

## E) Stock jamais négatif
  curl -s http://localhost:8081/api/books        -> stock = 0

## F) Pricing down -> fallback
  docker compose stop pricing-service
  curl -X POST http://localhost:8081/api/books -H "Content-Type: application/json" \
       -d '{"title":"TP-Fallback","author":"Demo","stock":10}'
  curl -s http://localhost:8081/api/books        -> ID_FALLBACK
  ./loadtest.sh ID_FALLBACK 30                   -> ~10 succès, ~20 conflits, tous les succès avec price 0.0
  docker compose start pricing-service

## G) Observabilité
  curl -s http://localhost:8081/actuator/metrics
  ./metrics.sh 8081                              (ou 8083 / 8084)
  curl -s http://localhost:8081/actuator/circuitbreakers
  curl -s http://localhost:8081/actuator/retryevents
  docker compose logs -f book-service-1          (lignes [RETRY] et [CIRCUIT-BREAKER])

Les métriques resilience4j apparaissent après le premier appel à pricing
(les instances sont créées à ce moment). Les compteurs sont PAR instance (8081, 8083, 8084).

## Remarque sur les chiffres
Les succès comptent aussi les emprunts faits avant le test (B). Après le test de la partie C,
le stock vaut 0 : pour refaire un test, créer un nouveau livre (titre différent : le titre est unique).
