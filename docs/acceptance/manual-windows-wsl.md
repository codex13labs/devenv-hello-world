# Manualna akceptacja E1.2 — Windows 11, WSL 2 i VS Code

Ta procedura dostarcza brakujących dowodów z rzeczywistego Windows 11, WSL 2,
VS Code GUI i przekazanego agenta SSH. Nie zastępuje testów automatycznych.
Wykonuj kroki na rewizji wskazanej przez właściciela PR; nie używaj stabilnego
tagu `v0.1.0`, dopóki cała akceptacja nie zakończy się powodzeniem.

## Zasady dowodowe

- Utwórz lokalny katalog `dist/acceptance/evidence/`; jest ignorowany przez Git.
- Screenshoty zapisuj jako PNG z nazwami podanymi niżej. Kadruj tylko okno
  istotne dla kroku; nie pokazuj tokenów, pełnych ścieżek profilu, adresów e-mail,
  fingerprintów prywatnych kont ani innych repozytoriów.
- Raportów Doctor nie edytuj. Przed przekazaniem otwórz pliki Markdown i sprawdź,
  czy nie zawierają danych, których nie chcesz udostępniać.
- Status wybierz wyłącznie z: `PASS`, `FAIL`, `BLOCKED`, `NOT RUN`.
- Wyniki wpisuj do `docs/acceptance/results-template.md` skopiowanego pod
  `dist/acceptance/ACCEPTANCE-RESULTS.md`.

## Przygotowanie

Wymagane: Windows 11, WSL 2 z dystrybucją opartą na Debianie, VS Code z
rozszerzeniem Dev Containers, działający Docker Engine dla wybranego profilu,
Git, Task, OpenSSH oraz osobisty fork testowy. Klucz uwierzytelniający i klucz
podpisujący muszą już należeć do właściciela; procedura ich nie tworzy ani nie
rejestruje.

### AT-E12-001 — przygotuj katalog wyników

- Kontekst: terminal WSL, katalog repozytorium.
- Akcja: `mkdir -p dist/acceptance/evidence` i skopiuj szablon:
  `cp docs/acceptance/results-template.md dist/acceptance/ACCEPTANCE-RESULTS.md`.
- Oczekiwane: oba cele istnieją i `git status --short` ich nie pokazuje.
- Dowód: `AT-E12-001-preparation.txt` z wynikiem `git status --short`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: sprawdź, czy pracujesz w katalogu z `Taskfile.yml`.

### AT-E12-002 — zarejestruj system i wersje

- Kontekst: PowerShell Windows, potem terminal WSL.
- Akcja: w PowerShell uruchom
  `powershell -NoProfile -File scripts/acceptance/collect.ps1`; w WSL uruchom
  `task acceptance:collect`.
- Oczekiwane: powstaną `windows-host-versions.txt` i `wsl-host-versions.txt` bez
  nazw hosta, zmiennych środowiska, kluczy i tokenów.
- Dowód: oba pliki oraz ręczny screenshot `AT-E12-002-system-versions.png`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: bez Task użyj `bash scripts/acceptance/collect.sh`.

### AT-E12-003 — sklonuj właściwą rewizję

- Warunek: własny fork i działające uwierzytelnianie SSH.
- Kontekst: terminal WSL na linuksowym systemie plików, nie `/mnt/c`.
- Akcja: `git clone git@github.com:<TWÓJ-LOGIN>/devenv-hello-world.git`, przejdź
  do repozytorium, `git fetch upstream pull/<NUMER-PR>/head:e1-2-acceptance` albo
  pobierz wskazaną przez właściciela gałąź, następnie
  `git switch --detach e1-2-acceptance` i `git rev-parse HEAD`.
- Oczekiwane: SHA jest identyczne z SHA PR podanym przez właściciela; brak zmian.
- Dowód: `AT-E12-003-revision.txt` z SHA i `git status --short`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie testuj przypadkowego `main`; porównaj SHA w GitHub PR.

### AT-E12-004 — otwórz workspace

- Kontekst: WSL i VS Code GUI.
- Akcja: `code devenv-hello-world.code-workspace`.
- Oczekiwane: VS Code otwiera pojedynczy folder `devenv-hello-world`, rekomenduje
  Dev Containers i nie pokazuje ostrzeżenia o niezaufanym pliku workspace.
- Dowód: `AT-E12-004-workspace.png` — całe okno bez prywatnego panelu konta.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: uruchom `code --version` w tej samej dystrybucji WSL.

### AT-E12-005 — uruchom Dev Container

- Kontekst: Command Palette VS Code.
- Akcja: **Dev Containers: Reopen in Container**; poczekaj na zakończenie
  `postCreateCommand: task setup`.
- Oczekiwane: zielony wskaźnik z nazwą kontenera, brak błędu build/setup, MySQL
  osiąga health `healthy`.
- Dowód: `AT-E12-005-reopen-container.png` i wyeksportowany, oczyszczony log
  **Dev Containers: Show Container Log** jako `AT-E12-005-container.log`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: zachowaj pełny błąd, ale usuń ścieżki profilu przed wysłaniem.

### AT-E12-006 — sprawdź host rozszerzeń

- Kontekst: Extensions view (`Ctrl+Shift+X`) w dołączonym VS Code.
- Akcja: wyszukaj `@installed` i sprawdź miejsca instalacji Dev Containers,
  ESLint, Prettier i Containers.
- Oczekiwane: Dev Containers działa lokalnie; ESLint, Prettier i Containers są
  dostępne w środowisku zdalnym zgodnie z opisem VS Code.
- Dowód: `AT-E12-006-extension-hosts.png` z widocznymi sekcjami Local/Container.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: użyj koła zębatego rozszerzenia i **Install in Dev Container**.

### AT-E12-007 — potwierdź użytkownika i workspace

- Kontekst: terminal w Dev Containerze.
- Akcja: `id`, `pwd`, `test -w .`, `test -w /tmp`,
  `findmnt -T /workspaces/devenv-hello-world`.
- Oczekiwane: użytkownik `node`, katalog `/workspaces/devenv-hello-world`, zapis
  w workspace i `/tmp`; brak uruchomienia uprzywilejowanego.
- Dowód: `AT-E12-007-container-user.txt` (bez innych mountów).
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: przebuduj kontener; nie stosuj `chmod -R 777`.

### AT-E12-008 — diagnostyka hosta

- Kontekst: osobny terminal WSL poza terminalem kontenera.
- Akcja: `task doctor:host -- --output dist/doctor/acceptance-host.json`.
- Oczekiwane: raport ma profil `wsl-linux`; każdy niezaliczony check zawiera
  prawdziwy status i remediation; kod wyjścia odpowiada raportowi.
- Dowód: JSON i odpowiadający Markdown w `dist/doctor/`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: `docs/diagnostics/troubleshooting.md`, sekcje HOST/DKR.

### AT-E12-009 — diagnostyka kontenera

- Kontekst: terminal Dev Containera.
- Akcja: `task doctor:container -- --output dist/doctor/acceptance-container.json`.
- Oczekiwane: kontekst `container`, użytkownik bez roota, poprawny workspace,
  toolchain, zapis `/tmp`, sieć i zależności; GUI-only checks mogą być manualne.
- Dowód: JSON i Markdown raportu.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie interpretuj headless Compose jako dowodu VS Code GUI.

### AT-E12-010 — sprawdź realne przekazanie agenta SSH

- Kontekst: terminal Dev Containera.
- Akcja: `ssh-add -l`, następnie `task doctor:workflow`.
- Oczekiwane: `ssh-add` komunikuje się z agentem i pokazuje oczekiwane publiczne
  fingerprinty; Doctor wykonuje i weryfikuje podpis w repozytorium tymczasowym.
- Dowód: `AT-E12-010-agent.txt` z zamazanymi komentarzami kluczy; zachowaj statusy
  Doctor `SSH-101..106`, nie publikuj prywatnych kluczy.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: uruchom agenta na hoście przed ponownym otwarciem kontenera.

### AT-E12-011 — porównaj role kluczy

- Kontekst: host WSL i Dev Container.
- Akcja: zapisz `git config --get gpg.format`,
  `git config --get user.signingkey`; porównaj fingerprint publicznego klucza
  podpisującego z `ssh-add -l`. Uwierzytelnienie sprawdź przez `ssh -T git@github.com`.
- Oczekiwane: format `ssh`; tożsamość podpisująca jest dostępna; odpowiedź GitHub
  identyfikuje właściwe konto mimo typowego kodu wyjścia 1 bez dostępu shell.
- Dowód: `AT-E12-011-identities.txt`, zredaguj login, jeśli ma pozostać prywatny.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: klucz auth i signing mogą być różne; nie zmieniaj konfiguracji
  hosta tylko po to, by uzyskać PASS.

### AT-E12-012 — uruchom aplikację

- Kontekst: terminal Dev Containera.
- Akcja: `task dev`; pozostaw proces na pierwszym planie.
- Oczekiwane: Fastify nasłuchuje na `0.0.0.0:3000`, brak błędu MySQL, proces
  działa jako `node`.
- Dowód: `AT-E12-012-app-start.png` z ograniczonym fragmentem terminala.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: `task doctor:app` uruchamiaj dopiero po starcie.

### AT-E12-013 — otwórz przekazany port

- Kontekst: panel Ports i przeglądarka Windows.
- Akcja: znajdź port 3000, wybierz **Open in Browser**.
- Oczekiwane: adres loopback, strona „Hello, Developer!”, Application `Alive`,
  MySQL `Ready`, licznik numeryczny i dane runtime.
- Dowód: `AT-E12-013-forwarded-port.png` z panelem Ports oraz
  `AT-E12-013-playground.png` bez rozszerzeń przeglądarki ujawniających dane.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie publikuj portu na interfejsie sieciowym; użyj forwardingu.

### AT-E12-014 — wykonaj interakcję w playgroundzie

- Kontekst: przeglądarka.
- Akcja: zapisz wartość, wybierz **Increment counter**, odśwież stronę klawiszem
  `Ctrl+R`, przejdź klawiszem `Tab` przez skip link i przyciski.
- Oczekiwane: wartość rośnie dokładnie o 1 i pozostaje po reload; fokus jest
  widoczny; statusy są zrozumiałe.
- Dowód: `AT-E12-014-before.png`, `AT-E12-014-after.png`,
  `AT-E12-014-focus.png`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: porównaj z `docs/assets/screenshots/README.md`.

### AT-E12-015 — uruchom diagnostykę aplikacji

- Kontekst: drugi terminal Dev Containera przy działającym `task dev`.
- Akcja: `task doctor:app -- --output dist/doctor/acceptance-application.json`.
- Oczekiwane: kontrakty UI/API, health, readiness i rollback zapisu DB są zgodne;
  licznik użytkownika nie zmienia się wskutek diagnostyki.
- Dowód: JSON/Markdown oraz wartości licznika przed/po w wynikach.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: sprawdź `APP_URL`, jeśli aplikacja nie jest na porcie 3000.

### AT-E12-016 — sprawdź watch mode

- Kontekst: edytor VS Code, terminal aplikacji i przeglądarka.
- Akcja: tymczasowo zmień greeting w `src/routes/hello.ts`, zapisz, obserwuj
  restart `tsx`, ręcznie odśwież stronę, następnie przywróć plik i ponownie zapisz.
- Oczekiwane: oba zapisy restartują serwer; UI pokazuje zmianę i jej cofnięcie;
  `git diff -- src/routes/hello.ts` jest na końcu pusty.
- Dowód: `AT-E12-016-watch.png` i `AT-E12-016-clean-diff.txt`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: browser reload jest celowo ręczny.

### AT-E12-017 — zatrzymaj i uruchom aplikację

- Kontekst: terminal Dev Containera.
- Akcja: `Ctrl+C`, potwierdź brak odpowiedzi HTTP, ponownie `task dev`.
- Oczekiwane: kontrolowane zatrzymanie i ponowna gotowość bez utraty licznika.
- Dowód: `AT-E12-017-app-restart.txt` z kodami HTTP i wartościami licznika.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie zatrzymuj całego Docker Engine.

### AT-E12-018 — sprawdź trwałość bazy po restarcie środowiska

- Kontekst: Command Palette VS Code.
- Akcja: zanotuj licznik, **Dev Containers: Close Remote Connection**, potem
  ponownie otwórz workspace w kontenerze, uruchom `task dev` i odśwież UI.
- Oczekiwane: named volume zachowuje wartość; MySQL wraca do `Ready`.
- Dowód: `AT-E12-018-persistence.png` i wartości przed/po.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie używaj **Delete Volume** ani `down --volumes`.

### AT-E12-019 — przebuduj Dev Container

- Kontekst: Command Palette.
- Akcja: **Dev Containers: Rebuild Container**; po zakończeniu `task dev`.
- Oczekiwane: build i frozen install przechodzą, użytkownik pozostaje `node`,
  licznik bazy pozostaje, `/tmp` działa, `no-new-privileges` nie jest usunięte.
- Dowód: `AT-E12-019-rebuild.png`, oczyszczony log i wartość licznika.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: historyczny problem `/tmp` ma nieznaną przyczynę; nie wyłączaj
  zabezpieczeń jako obejścia.

### AT-E12-020 — wykonaj pierwsze podpisane ćwiczenie

- Warunek: pracuj w osobnym klonie forka lub odtwórz branch po teście.
- Kontekst: Dev Container, root repozytorium.
- Akcja: wykonaj kolejno wszystkie polecenia z
  `labs/01-first-contribution/README.md`, łącznie z `task lab:validate`, diffem,
  `git commit -S` i `git verify-commit HEAD`.
- Oczekiwane: poprawny JSON, jeden zamierzony plik i poprawny podpis lokalny.
- Dowód: `AT-E12-020-local-signature.txt`; usuń komentarze kluczy i e-mail.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie kopiuj prywatnego klucza do kontenera.

### AT-E12-021 — wypchnij wyłącznie do osobistego forka

- Kontekst: terminal Dev Containera.
- Akcja: `git remote -v`; potwierdź, że `origin` to osobisty fork, potem
  `git push -u origin exercise/first-contribution`.
- Oczekiwane: utworzona zostaje tylko gałąź w forku; upstream nie otrzymuje PR.
- Dowód: `AT-E12-021-fork-branch.png` bez tokenów i prywatnych adresów.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: jeśli origin wskazuje upstream, przerwij bez pushu.

### AT-E12-022 — sprawdź GitHub Verified

- Kontekst: GitHub w przeglądarce.
- Akcja: otwórz stronę nowego commita w osobistym forku, rozwiń badge podpisu.
- Oczekiwane: **Verified** i właściwa tożsamość; lokalne `git verify-commit` nadal
  pozostaje osobnym dowodem kryptograficznym.
- Dowód: `AT-E12-022-github-verified.png`; nie pokazuj prywatnego e-maila.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: sprawdź publiczny signing key powiązany z kontem GitHub; nie
  przepisuj historii opublikowanego upstreamu.

### AT-E12-023 — wygeneruj zgodny raport łączony

- Warunek: raporty host, container, application i workflow pochodzą z tego samego
  SHA i bieżącej wersji Doctor.
- Kontekst: Dev Container.
- Akcja: `task doctor:report`; odczytaj `dist/doctor/summary.json` i `.md`.
- Oczekiwane: cztery zgodne konteksty; brak odrzuconych lub brakujących raportów;
  exit 0 tylko jeśli źródła faktycznie potwierdzają gotowość.
- Dowód: oba pliki summary i cztery raporty źródłowe.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: raport stale/malformed/incompatible należy wygenerować ponownie,
  nigdy ręcznie „naprawiać”.

### AT-E12-024 — zatrzymaj właściwe środowisko

- Kontekst: VS Code i host WSL.
- Akcja: zatrzymaj `task dev`, wybierz **Dev Containers: Close Remote
  Connection**, następnie sprawdź `docker ps --filter label=com.docker.compose.project`.
- Oczekiwane: kontenery projektu są zatrzymane zgodnie z `stopCompose`; żaden
  niezwiązany stack nie został zmieniony; dane pozostają w named volume.
- Dowód: `AT-E12-024-final-containers.txt`, tylko filtrowany wynik projektu.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: nie używaj globalnego prune. Dla bezpośredniego stacka użyj
  jawnego `COMPOSE_PROJECT_NAME=... task compose:down`.

### AT-E12-025 — zamknij i przekaż wyniki

- Kontekst: host WSL.
- Akcja: uzupełnij wszystkie statusy, uruchom `git status --short`, sprawdź pliki
  pod kątem sekretów i utwórz archiwum:
  `tar -czf dist/acceptance/e1-2-owner-evidence.tar.gz -C dist/acceptance ACCEPTANCE-RESULTS.md evidence`.
- Oczekiwane: 25 statusów, lista braków z przyczynami, brak tracked zmian i brak
  sekretów; archiwum nie zawiera `.git`, kluczy ani surowego environment dump.
- Dowód: archiwum i `AT-E12-025-final-status.txt`.
- Wynik rzeczywisty: _uzupełnij_; status: _uzupełnij_.
- Troubleshooting: jeśli jakikolwiek krok jest `FAIL/BLOCKED`, nie deklaruj
  stabilnej gotowości; przekaż dokładny ID, wynik i dowód.

## Przekazanie do kolejnej analizy

Prześlij `e1-2-owner-evidence.tar.gz` oraz osobno listę ID `FAIL`, `BLOCKED` i
`NOT RUN`. Nie wysyłaj katalogu `.ssh`, plików credential managera, pełnego
`env`, tokenów `gh`, logów zawierających nagłówki HTTP ani screenshotów panelu
GitHub z prywatnymi ustawieniami konta.
