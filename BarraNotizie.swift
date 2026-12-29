import AppKit

// Da modificare a piacere
let argomentiProposti = ["intelligenza artificiale", "politica", "economia", "tecnologia",
                         "scienza", "salute", "sport", "esteri"]

// Icona di ogni argomento (simboli di sistema); quelli aggiunti a mano hanno l'etichetta
let icone = ["intelligenza artificiale": "cpu", "politica": "building.columns", "economia": "eurosign.circle",
             "tecnologia": "desktopcomputer", "scienza": "atom", "salute": "cross.case",
             "sport": "sportscourt", "esteri": "globe"]

func icona(_ argomento: String) -> NSImage? {
    NSImage(systemSymbolName: icone[argomento] ?? "tag", accessibilityDescription: argomento)
}

// Feed di un argomento (ultimi 2 giorni)
func indirizzoFeed(_ argomento: String) -> URL {
    let ricerca = "\"\(argomento)\""
    var c = URLComponents(string: "https://news.google.com/rss/search")!
    c.queryItems = [URLQueryItem(name: "q", value: "\(ricerca) when:2d"),
                    URLQueryItem(name: "hl", value: "it"),
                    URLQueryItem(name: "gl", value: "IT"),
                    URLQueryItem(name: "ceid", value: "IT:it")]
    // un "+" lasciato così verrebbe letto come spazio
    c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
    return c.url!
}
let tempiDisponibili = [5, 8, 15, 30, 60, 0]  // secondi per titolo, 0 = fermo
let secondiTraAggiornamenti = 600.0

struct Notizia {
    var titolo = ""
    var link = ""
    var fonte = ""
    var data: Date?
}

final class LettoreRSS: NSObject, XMLParserDelegate {
    private var notizie: [Notizia] = []
    private var corrente: Notizia?
    private var testo = ""

    static let formatoRSS: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return f
    }()

    func leggi(_ dati: Data) -> [Notizia] {
        let parser = XMLParser(data: dati)
        parser.delegate = self
        parser.parse()
        return notizie
    }

    func parser(_ parser: XMLParser, didStartElement nome: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        if nome == "item" { corrente = Notizia() }
        testo = ""
    }

    func parser(_ parser: XMLParser, foundCharacters stringa: String) { testo += stringa }

    func parser(_ parser: XMLParser, didEndElement nome: String, namespaceURI: String?,
                qualifiedName: String?) {
        let valore = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        switch nome {
        case "title": corrente?.titolo = valore
        case "link": corrente?.link = valore
        case "source": corrente?.fonte = valore
        case "pubDate": corrente?.data = LettoreRSS.formatoRSS.date(from: valore)
        case "item":
            if var n = corrente {
                // Google aggiunge " - Testata" in coda al titolo
                let coda = " - " + n.fonte
                if n.titolo.hasSuffix(coda) { n.titolo.removeLast(coda.count) }
                notizie.append(n)
            }
            corrente = nil
        default: break
        }
    }
}

// Il pulsante risponde al primo clic anche se l'app non è in primo piano
final class Freccia: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class VistaBarra: NSView {
    // sopra: argomenti (gialle, doppie); sotto: notizie (bianche)
    let indietro = Freccia()
    let avanti = Freccia()
    let argomentoPrima = Freccia()
    let argomentoDopo = Freccia()
    let copia = Freccia()
    var tasti: [Freccia] { [indietro, avanti, argomentoPrima, argomentoDopo, copia] }
    let dettagli = NSTextField(labelWithString: "")
    let fonte = NSTextField(labelWithString: "Notizie")
    let titolo = NSTextField(wrappingLabelWithString: "Carico il feed…")
    var alClic: () -> Void = {}
    var alPassaggio: (Bool) -> Void = { _ in }
    var alPassaggioIcona: (Bool) -> Void = { _ in }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        // activeAlways: la barra non è mai l'app in primo piano
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: nil))
        // zona dell'icona: i suggerimenti di sistema non compaiono se l'app non è in primo piano
        addTrackingArea(NSTrackingArea(rect: NSRect(x: 34, y: bounds.height - 23, width: 20, height: 20),
                                       options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: ["icona": true]))
    }
    override func mouseEntered(with event: NSEvent) {
        if event.trackingArea?.userInfo?["icona"] != nil { alPassaggioIcona(true) } else { alPassaggio(true) }
    }
    override func mouseExited(with event: NSEvent) {
        if event.trackingArea?.userInfo?["icona"] != nil { alPassaggioIcona(false) } else { alPassaggio(false) }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.08, alpha: 0.85).cgColor
        layer?.cornerRadius = 16

        fonte.font = .systemFont(ofSize: 10, weight: .semibold)
        fonte.textColor = .systemYellow
        fonte.lineBreakMode = .byTruncatingTail
        titolo.font = .systemFont(ofSize: 13, weight: .medium)
        titolo.textColor = .white
        titolo.maximumNumberOfLines = 2
        titolo.cell?.truncatesLastVisibleLine = true
        titolo.isSelectable = false

        dettagli.font = .systemFont(ofSize: 10, weight: .semibold)
        dettagli.textColor = .systemYellow
        dettagli.alignment = .right

        let h = frame.height, w = frame.width - 72
        fonte.frame = NSRect(x: 36, y: h - 20, width: w - 156, height: 14)
        dettagli.frame = NSRect(x: 36 + w - 154, y: h - 20, width: 134, height: 14)
        titolo.frame = NSRect(x: 36, y: 2, width: w, height: h - 23)
        addSubview(fonte)
        addSubview(dettagli)
        addSubview(titolo)

        copia.title = ""
        copia.imagePosition = .imageOnly
        copia.isBordered = false
        copia.contentTintColor = .white
        copia.toolTip = "Copia titolo, fonte e link"
        copia.frame = NSRect(x: 36 + w - 17, y: h - 22, width: 18, height: 18)
        mostraIconaCopia("doc.on.doc")
        addSubview(copia)

        let destra = frame.width - 34
        let disposizione: [(Freccia, String, CGFloat, CGFloat, NSColor, String)] = [
            (indietro, "chevron.left", 4, 0, .white, "Notizia precedente"),
            (avanti, "chevron.right", destra, 0, .white, "Notizia successiva"),
            (argomentoPrima, "chevron.left.2", 4, h / 2, .systemYellow, "Argomento precedente"),
            (argomentoDopo, "chevron.right.2", destra, h / 2, .systemYellow, "Argomento successivo")]
        for (tasto, simbolo, x, y, colore, nome) in disposizione {
            tasto.title = ""
            tasto.image = NSImage(systemSymbolName: simbolo, accessibilityDescription: nome)?
                .withSymbolConfiguration(.init(pointSize: 14, weight: .bold))
            tasto.imagePosition = .imageOnly
            tasto.isBordered = false
            tasto.contentTintColor = colore
            tasto.toolTip = nome
            tasto.frame = NSRect(x: x, y: y, width: 30, height: h / 2)
            addSubview(tasto)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    func mostraIconaCopia(_ simbolo: String) {
        copia.image = NSImage(systemSymbolName: simbolo, accessibilityDescription: "Copia")?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
    }

    // il clic vale su tutta la barra, anche sopra le scritte
    override func hitTest(_ punto: NSPoint) -> NSView? {
        for tasto in tasti where tasto.frame.contains(punto) { return tasto }
        return frame.contains(punto) ? self : nil
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { alClic() }
}

final class Barra: NSObject, NSApplicationDelegate {
    var pannello: NSPanel!
    var vista: VistaBarra!
    var archivio: [String: (notizie: [Notizia], quando: Date)] = [:]
    var posizioni: [String: Int] = [:]
    var argomento = UserDefaults.standard.string(forKey: "argomento") ?? "intelligenza artificiale"
    var personali = UserDefaults.standard.stringArray(forKey: "personali") ?? []
    var elenco: [String] { argomentiProposti + personali }
    var notizie: [Notizia] { Array((archivio[argomento]?.notizie ?? []).prefix(quante)) }
    var quante = UserDefaults.standard.object(forKey: "quante") == nil ? 100 : UserDefaults.standard.integer(forKey: "quante")
    var indice = 0
    var rotazione: Timer?
    var mouseSopra = false
    var nuoveArrivate: Set<String> = []  // link non ancora passati sulla barra
    // la scelta fatta dal menù viene ricordata
    var secondiPerTitolo = UserDefaults.standard.object(forKey: "secondiPerTitolo") as? Int ?? 8

    func applicationDidFinishLaunching(_ n: Notification) {
        posiziona()
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.posiziona() }

        aggiorna()
        riavviaRotazione()
        Timer.scheduledTimer(withTimeInterval: secondiTraAggiornamenti, repeats: true) { [weak self] _ in self?.aggiorna() }
    }

    // In basso a destra, nella fascia del Dock
    func posiziona() {
        guard let schermo = NSScreen.screens.first else { return }
        let fascia = schermo.visibleFrame.minY - schermo.frame.minY
        let altezza = min(max(fascia - 12, 56), 74)
        let larghezza = min(schermo.frame.width * 0.24, 460)
        let riquadro = NSRect(x: schermo.frame.maxX - larghezza - 10, y: schermo.frame.minY + 6,
                              width: larghezza, height: altezza)

        pannello?.orderOut(nil)
        pannello = NSPanel(contentRect: riquadro, styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered, defer: false)
        pannello.level = .statusBar
        pannello.collectionBehavior = [.canJoinAllSpaces, .stationary]
        pannello.isOpaque = false
        pannello.backgroundColor = .clear
        pannello.hidesOnDeactivate = false

        vista = VistaBarra(frame: NSRect(origin: .zero, size: riquadro.size))
        vista.alClic = { [weak self] in self?.apri() }
        mouseSopra = false
        vista.alPassaggio = { [weak self] sopra in
            self?.mouseSopra = sopra
            self?.riavviaRotazione()
        }
        vista.indietro.target = self
        vista.indietro.action = #selector(precedente)
        vista.avanti.target = self
        vista.avanti.action = #selector(avanti)
        vista.argomentoPrima.target = self
        vista.argomentoPrima.action = #selector(argomentoPrecedente)
        vista.argomentoDopo.target = self
        vista.argomentoDopo.action = #selector(argomentoSuccessivo)
        vista.copia.target = self
        vista.copia.action = #selector(copiaNotizia)
        vista.alPassaggioIcona = { [weak self] sopra in
            guard let self else { return }
            if sopra {
                self.vista.fonte.attributedStringValue = self.intestazione(self.argomento.uppercased())
            } else {
                self.mostra()
            }
        }
        let menu = NSMenu()
        for (nome, azione) in [("Notizia precedente", #selector(precedente)), ("Notizia successiva", #selector(avanti)), ("Aggiorna ora", #selector(aggiorna))] {
            menu.addItem(withTitle: nome, action: azione, keyEquivalent: "").target = self
        }
        let voceArgomenti = menu.addItem(withTitle: "Argomento", action: nil, keyEquivalent: "")
        voceArgomenti.submenu = menuArgomenti()
        let numeri = NSMenu()
        for n in stride(from: 20, through: 100, by: 10) {
            let voce = numeri.addItem(withTitle: "\(n) notizie", action: #selector(cambiaNumero(_:)), keyEquivalent: "")
            voce.target = self
            voce.tag = n
            voce.state = n == quante ? .on : .off
        }
        menu.addItem(withTitle: "Numero di notizie", action: nil, keyEquivalent: "").submenu = numeri
        let tempi = NSMenu()
        for secondi in tempiDisponibili {
            let voce = tempi.addItem(withTitle: secondi == 0 ? "Fermo" : "\(secondi) secondi",
                                     action: #selector(cambiaTempo(_:)), keyEquivalent: "")
            voce.target = self
            voce.tag = secondi
            voce.state = secondi == secondiPerTitolo ? .on : .off
        }
        menu.addItem(withTitle: "Tempo di scorrimento", action: nil, keyEquivalent: "").submenu = tempi
        let avvio = menu.addItem(withTitle: "Avvia al login", action: #selector(cambiaAvvio(_:)), keyEquivalent: "")
        avvio.target = self
        avvio.state = FileManager.default.fileExists(atPath: fileAvvio.path) ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: "Esci", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        vista.menu = menu
        pannello.contentView = vista
        pannello.orderFrontRegardless()
        mostra()
    }

    // L'avvio al login dipende dalla presenza di questo file
    var fileAvvio: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/local.barranotizie.plist")
    }

    @objc func cambiaAvvio(_ voce: NSMenuItem) {
        do {
            if voce.state == .on {
                try FileManager.default.removeItem(at: fileAvvio)
            } else {
                let programma = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Applications/BarraNotizie.app/Contents/MacOS/BarraNotizie").path
                let contenuto: [String: Any] = ["Label": "local.barranotizie", "ProgramArguments": [programma],
                                                "RunAtLoad": true, "LimitLoadToSessionType": "Aqua"]
                try FileManager.default.createDirectory(at: fileAvvio.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try PropertyListSerialization.data(fromPropertyList: contenuto, format: .xml, options: 0)
                    .write(to: fileAvvio)
            }
        } catch {
            print("Avvio al login non modificato: \(error.localizedDescription)")
        }
        voce.state = FileManager.default.fileExists(atPath: fileAvvio.path) ? .on : .off
    }

    func menuArgomenti() -> NSMenu {
        let sottomenu = NSMenu()
        for nome in elenco {
            let voce = sottomenu.addItem(withTitle: nome.prefix(1).uppercased() + nome.dropFirst(),
                                      action: #selector(cambiaArgomento(_:)), keyEquivalent: "")
            voce.target = self
            voce.representedObject = nome
            voce.image = icona(nome)
            voce.state = nome == argomento ? .on : .off
        }
        sottomenu.addItem(.separator())
        sottomenu.addItem(withTitle: "Aggiungi argomento…", action: #selector(nuovoArgomento), keyEquivalent: "").target = self
        return sottomenu
    }

    @objc func cambiaArgomento(_ scelta: NSMenuItem) {
        if let nome = scelta.representedObject as? String { passa(a: nome) }
    }

    @objc func argomentoPrecedente() { scorriArgomenti(-1) }
    @objc func argomentoSuccessivo() { scorriArgomenti(1) }

    func scorriArgomenti(_ passo: Int) {
        let i = elenco.firstIndex(of: argomento) ?? 0
        passa(a: elenco[(i + passo + elenco.count) % elenco.count])
    }

    // Ogni argomento ricorda il punto a cui si era arrivati
    func passa(a nome: String) {
        posizioni[argomento] = indice
        argomento = nome
        indice = posizioni[nome] ?? 0
        UserDefaults.standard.set(nome, forKey: "argomento")
        vista.menu?.item(withTitle: "Argomento")?.submenu = menuArgomenti()
        mostra()
        riavviaRotazione()
        let eta = archivio[nome].map { Date().timeIntervalSince($0.quando) }
        if eta == nil || eta! > secondiTraAggiornamenti { aggiorna() }
    }

    @objc func nuovoArgomento() {
        let avviso = NSAlert()
        avviso.messageText = "Nuovo argomento"
        avviso.informativeText = "Scrivi le parole da cercare nelle notizie."
        let campo = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        avviso.accessoryView = campo
        avviso.addButton(withTitle: "Aggiungi")
        avviso.addButton(withTitle: "Annulla")
        avviso.window.initialFirstResponder = campo
        NSApp.activate(ignoringOtherApps: true)
        guard avviso.runModal() == .alertFirstButtonReturn else { return }
        let nome = campo.stringValue.replacingOccurrences(of: "\"", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !nome.isEmpty else { return }
        if !elenco.contains(nome) {
            personali.append(nome)
            UserDefaults.standard.set(personali, forKey: "personali")
        }
        passa(a: nome)
    }

    @objc func cambiaNumero(_ scelta: NSMenuItem) {
        quante = scelta.tag
        UserDefaults.standard.set(quante, forKey: "quante")
        scelta.menu?.items.forEach { $0.state = $0 === scelta ? .on : .off }
        indice = 0
        posizioni = [:]
        mostra()
    }

    @objc func aggiorna() {
        let nome = argomento
        URLSession.shared.dataTask(with: indirizzoFeed(nome)) { [weak self] dati, _, errore in
            let nuove = (dati.map { LettoreRSS().leggi($0) } ?? [])
                .sorted { ($0.data ?? .distantPast) > ($1.data ?? .distantPast) }
            DispatchQueue.main.async {
                guard let self else { return }
                if nuove.isEmpty {
                    print("Feed non letto (\(nome)): \(errore?.localizedDescription ?? "nessuna notizia")")
                    if nome == self.argomento, self.notizie.isEmpty { self.vista.titolo.stringValue = "Nessuna notizia trovata" }
                    return
                }
                // dopo l'aggiornamento si resta sulla stessa notizia, se c'è ancora
                let posizione = nome == self.argomento ? self.indice : self.posizioni[nome] ?? 0
                let vecchie = self.archivio[nome]?.notizie ?? []
                let link = vecchie.indices.contains(posizione) ? vecchie[posizione].link : nil
                // al primo caricamento non c'è un confronto, quindi niente pallini
                if !vecchie.isEmpty {
                    self.nuoveArrivate.formUnion(Set(nuove.map(\.link)).subtracting(vecchie.map(\.link)))
                }
                self.archivio[nome] = (nuove, Date())
                let nuovaPosizione = nuove.prefix(self.quante).firstIndex { $0.link == link } ?? 0
                self.posizioni[nome] = nuovaPosizione
                if nome == self.argomento {
                    self.indice = nuovaPosizione
                    self.mostra()
                }
                print("\(nome): lette \(nuove.count) notizie")
                self.istantanea()
            }
        }.resume()
    }

    @objc func avanti() { sposta(1) }
    @objc func precedente() { sposta(-1) }

    func sposta(_ passo: Int) {
        guard !notizie.isEmpty else { return }
        nuoveArrivate.remove(notizie[min(indice, notizie.count - 1)].link)  // ormai vista
        indice = (indice + passo + notizie.count) % notizie.count
        mostra()
        riavviaRotazione()  // dopo un cambio il titolo resta per l'intero intervallo
    }

    @objc func cambiaTempo(_ scelta: NSMenuItem) {
        secondiPerTitolo = scelta.tag
        UserDefaults.standard.set(secondiPerTitolo, forKey: "secondiPerTitolo")
        scelta.menu?.items.forEach { $0.state = $0 === scelta ? .on : .off }
        riavviaRotazione()
    }

    func riavviaRotazione() {
        rotazione?.invalidate()
        rotazione = nil
        guard secondiPerTitolo > 0, !mouseSopra else { return }
        rotazione = Timer.scheduledTimer(withTimeInterval: Double(secondiPerTitolo), repeats: true) { [weak self] _ in self?.avanti() }
    }

    // icona dell'argomento seguita da un testo
    func intestazione(_ testo: String) -> NSAttributedString {
        let stile = NSMutableParagraphStyle()
        stile.lineBreakMode = .byTruncatingTail
        let attributi: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: NSColor.systemYellow, .paragraphStyle: stile]
        let riga = NSMutableAttributedString()
        let colori = NSImage.SymbolConfiguration(pointSize: 10, weight: .semibold)
            .applying(.init(paletteColors: [.systemYellow]))
        if let immagine = icona(argomento)?.withSymbolConfiguration(colori) {
            let allegato = NSTextAttachment()
            allegato.image = immagine
            allegato.bounds = NSRect(x: 0, y: -2, width: immagine.size.width, height: immagine.size.height)
            riga.append(NSAttributedString(attachment: allegato))
            riga.append(NSAttributedString(string: " "))
        }
        let inizio = riga.length
        riga.append(NSAttributedString(string: testo))
        riga.addAttributes(attributi, range: NSRange(location: 0, length: riga.length))
        // icona gialla (vedi sopra), fonte azzurra
        riga.addAttribute(.foregroundColor, value: NSColor.systemCyan,
                          range: NSRange(location: inizio, length: riga.length - inizio))
        return riga
    }

    func mostra() {
        guard !notizie.isEmpty else {
            vista.fonte.attributedStringValue = intestazione(argomento.uppercased())
            vista.dettagli.stringValue = ""
            vista.titolo.stringValue = "Carico il feed…"
            return
        }
        indice = min(indice, notizie.count - 1)
        let n = notizie[indice]
        vista.fonte.attributedStringValue = intestazione(n.fonte.uppercased())
        // numero verde, data arancione, pallino delle nuove rosso
        let destra = NSMutableParagraphStyle()
        destra.alignment = .right
        let riga = NSMutableAttributedString()
        func aggiungi(_ testo: String, _ colore: NSColor) {
            riga.append(NSAttributedString(string: testo, attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: colore, .paragraphStyle: destra]))
        }
        if nuoveArrivate.contains(n.link) { aggiungi("● ", .systemRed) }
        aggiungi("\(indice + 1)/\(notizie.count)", .systemGreen)
        if let data = n.data {
            let f = DateFormatter()
            f.dateFormat = "dd/MM HH:mm"
            aggiungi("  ·  ", .systemGray)
            aggiungi(f.string(from: data), .systemOrange)
        }
        vista.dettagli.attributedStringValue = riga
        vista.titolo.stringValue = n.titolo
    }

    @objc func copiaNotizia() {
        guard notizie.indices.contains(indice) else { return }
        let n = notizie[indice]
        var origine = n.fonte
        if let data = n.data {
            let f = DateFormatter()
            f.dateFormat = "dd/MM/yyyy"
            origine += ", " + f.string(from: data)
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString("\(n.titolo)\n\(origine)\n\(n.link)", forType: .string)
        // la spunta conferma la copia
        let barraCorrente: VistaBarra = vista
        barraCorrente.mostraIconaCopia("checkmark")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { barraCorrente.mostraIconaCopia("doc.on.doc") }
    }

    func apri() {
        guard !notizie.isEmpty, let url = URL(string: notizie[indice].link), url.scheme == "https" else { return }
        NSWorkspace.shared.open(url)
    }

    // Solo per le prove: salva l'immagine della barra se richiesto
    func istantanea() {
        guard let file = ProcessInfo.processInfo.environment["ISTANTANEA"],
              let bmp = vista.bitmapImageRepForCachingDisplay(in: vista.bounds) else { return }
        vista.cacheDisplay(in: vista.bounds, to: bmp)
        try? bmp.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: file))
    }
}

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
let barra = Barra()
app.delegate = barra
app.setActivationPolicy(.accessory)

// Senza questo menù nascosto, Cmd+V non funziona nella finestra "Nuovo argomento"
let modifica = NSMenu(title: "Modifica")
modifica.addItem(withTitle: "Taglia", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
modifica.addItem(withTitle: "Copia", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
modifica.addItem(withTitle: "Incolla", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
modifica.addItem(withTitle: "Seleziona tutto", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
app.mainMenu = NSMenu()
app.mainMenu?.addItem(withTitle: "Modifica", action: nil, keyEquivalent: "").submenu = modifica
app.run()
