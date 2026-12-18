# Genere les schemas blocs (vue entite) de tous les exercices du TP, au format SVG.
# Style repris de la photo du tableau (ex_mae) : nom de l'entite au-dessus du bloc,
# horloge clk dessinee comme une source (cercle), entrees a gauche, sorties a droite.
import os, sys

OUT = sys.argv[1]

FONT = "Arial, Helvetica, 'Liberation Sans', sans-serif"
BLEU = "#1f5fa8"
BLEU_FONCE = "#0d3b70"
BLEU_CLAIR = "#eaf1fa"
GRIS = "#6b6b6b"
NOIR = "#222"
JAUNE = "#b9770e"


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


class Svg:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.items = []

    def add(self, s):
        self.items.append(s)

    def text(self, x, y, s, size=16, anchor="start", weight="normal", fill=NOIR, style="normal", family=None):
        fam = f' font-family="{family}"' if family else ""
        self.add(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" font-weight="{weight}" '
                 f'font-style="{style}" fill="{fill}"{fam}>{esc(s)}</text>')

    def line(self, x1, y1, x2, y2, arrow=True, color=NOIR, width=2.2, dash=None):
        m = ' marker-end="url(#fl)"' if arrow else ""
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{width}"{d}{m}/>')

    def path(self, d, arrow=True, color=NOIR, width=2.2, dash=None):
        m = ' marker-end="url(#fl)"' if arrow else ""
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}"{da}{m}/>')

    def rect(self, x, y, w, h, fill="#fff", stroke=NOIR, width=2.5, rx=0, dash=None):
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"{da}/>')

    def bloc(self, x, y, w, h, lignes):
        """Sous-bloc interne : rectangle bleu, 1re ligne en gras."""
        self.rect(x, y, w, h, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
        n = len(lignes)
        y0 = y + h / 2 - (n - 1) * 11 + 6
        for i, (s, extra) in enumerate(lignes):
            col = "#ffe08a" if extra == "jaune" else "#fff"
            self.text(x + w / 2, y0 + i * 22, s, size=18 if i == 0 else 14, anchor="middle",
                      weight="bold" if i == 0 else "normal", fill=col)

    def save(self, nom):
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}" font-family="{FONT}">\n'
                '  <defs>\n'
                '    <marker id="fl" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6.5" markerHeight="6.5" orient="auto-start-reverse">\n'
                f'      <path d="M0,0 L10,5 L0,10 z" fill="{NOIR}"/>\n'
                '    </marker>\n'
                '  </defs>\n'
                f'  <rect width="{self.w}" height="{self.h}" fill="#fff"/>\n')
        body = "\n".join("  " + s for s in self.items)
        os.makedirs(os.path.dirname(nom), exist_ok=True)
        with open(nom, "w", encoding="utf-8") as f:
            f.write(head + body + "\n</svg>\n")


# --------------------------------------------------------------------------
# Elements communs
# --------------------------------------------------------------------------
X_DEP = 215      # debut des fleches d'entree
X_CLK = 125      # abscisse de la source d'horloge


def entree(s, y, x_box, nom, note, bus=None):
    s.line(X_DEP, y, x_box, y)
    s.text(X_DEP + 4, y - 9, nom, size=19, weight="bold")
    if note:
        s.text(X_DEP + 4, y + 21, note, size=14, fill=GRIS)
    if bus:
        bus_marque(s, x_box - 45, y, bus)


def horloge(s, y_cercle, y, x_box, note="FPGA_CLK1_50 · 50 MHz", nom=None):
    r = 30
    if nom:
        s.text(X_DEP + 4, y - 9, nom, size=19, weight="bold")
    s.add(f'<circle cx="{X_CLK}" cy="{y_cercle}" r="{r}" fill="#fff" stroke="{NOIR}" stroke-width="2.5"/>')
    s.add(f'<circle cx="{X_CLK}" cy="{y_cercle}" r="{r + 5}" fill="none" stroke="{NOIR}" stroke-width="1.2" opacity="0.5"/>')
    s.text(X_CLK, y_cercle + 7, "clk", size=20, anchor="middle", weight="bold")
    s.text(X_CLK, y_cercle - r - 14, note, size=14, anchor="middle", fill=GRIS)
    s.path(f"M {X_CLK},{y_cercle + r} L {X_CLK},{y} L {x_box},{y}")
    # symbole d'entree d'horloge (front montant) a l'interieur du bloc
    s.path(f"M {x_box},{y - 9} L {x_box + 14},{y} L {x_box},{y + 9}", arrow=False, width=2)


def sortie(s, y, x_box, nom, note, bus=None, longueur=125):
    s.line(x_box, y, x_box + longueur, y)
    s.text(x_box + longueur + 10, y + 7, nom, size=19, weight="bold")
    if note:
        s.text(x_box + longueur + 10, y + 29, note, size=14, fill=GRIS)
    if bus:
        bus_marque(s, x_box + longueur / 2, y, bus)


def bus_marque(s, x, y, n):
    s.line(x - 7, y + 10, x + 7, y - 10, arrow=False, width=2)
    s.text(x + 9, y - 10, str(n), size=14, weight="bold")


def entite(s, x, y, w, h, nom, sous_titre=None):
    s.rect(x, y, w, h, fill="#fff", stroke=NOIR, width=2.8)
    s.text(x + 6, y - 14, nom, size=26, weight="bold", family="'DejaVu Sans Mono', 'Courier New', monospace")
    if sous_titre:
        s.text(x + w, y - 14, sous_titre, size=14, anchor="end", fill=GRIS, style="italic")


def generique(s, x, y, txt):
    s.text(x, y, txt, size=15, fill=JAUNE, weight="bold", family="'DejaVu Sans Mono', 'Courier New', monospace")


def titre(s, txt):
    s.text(s.w / 2, 38, txt, size=22, anchor="middle", weight="bold")


def pied(s, lignes):
    y = s.h - 18 - (len(lignes) - 1) * 22
    for i, l in enumerate(lignes):
        s.text(s.w / 2, y + i * 22, l, size=14, anchor="middle", fill=GRIS)


def centre_box(s, x, y, w, h, lignes):
    n = len(lignes)
    y0 = y + h / 2 - (n - 1) * 13 + 6
    for i, l in enumerate(lignes):
        s.text(x + w / 2, y0 + i * 26, l, size=18 if i == 0 else 16, anchor="middle",
               fill=BLEU if i == 0 else GRIS, weight="bold" if i == 0 else "normal",
               style="normal" if i == 0 else "italic")


NOTE_PIED = "En gris : branchement sur la carte DE10-Nano (Cyclone V 5CSEBA6U23I7)."


# --------------------------------------------------------------------------
# Schema simple : rst, clk (+ autres entrees) -> bloc -> sorties
# --------------------------------------------------------------------------
def schema_simple(fichier, titre_txt, nom, entrees, sorties, contenu, gen=None, pied_txt=None, w=1100):
    """entrees : liste de (nom, note, bus) ; 'clk' est dessine comme une source d'horloge."""
    BOX_X, BOX_W, TOP = 400, 370, 140
    pas = 72
    ys = [TOP + 55 + i * pas for i in range(len(entrees))]
    h_box = max(ys[-1] - TOP + 55, 230)
    pied_l = [NOTE_PIED] + (pied_txt or [])
    H = TOP + h_box + 40 + 22 * len(pied_l) + 10
    s = Svg(w, H)
    titre(s, titre_txt)
    entite(s, BOX_X, TOP, BOX_W, h_box, nom)
    for (n, note, bus), y in zip(entrees, ys):
        if n == "clk":
            horloge(s, TOP - 5, y, BOX_X, note=note)
        else:
            entree(s, y, BOX_X, n, note, bus)
    # sorties centrees verticalement sur les entrees
    ys_s = [TOP + h_box / 2 + (i - (len(sorties) - 1) / 2) * pas for i in range(len(sorties))]
    for (n, note, bus), y in zip(sorties, ys_s):
        sortie(s, y, BOX_X + BOX_W, n, note, bus)
    y_c = TOP + (24 if gen else 0)
    centre_box(s, BOX_X, y_c, BOX_W, h_box - (24 if gen else 0), contenu)
    if gen:
        generique(s, BOX_X + 16, TOP + 28, gen)
    pied(s, pied_l)
    s.save(fichier)


CLK = ("clk", "FPGA_CLK1_50 · 50 MHz", None)
RST_BAS = ("rst", "KEY0 · actif bas", None)

# Prise en main : TimerLed (entite BE_Start)
schema_simple(f"{OUT}/00_TimerLed_BE_Start/schemas/schema_BE_Start.svg",
              "Prise en main : TimerLed, LED clignotant à 1 Hz",
              "BE_Start",
              [RST_BAS, CLK],
              [("led", "LED0", None)],
              ["Diviseur de fréquence", "50 MHz → 1 Hz", "led bascule tous les max cycles"],
              gen="generic max = 25 000 000 (0,5 s)")

# Exercice 1
schema_simple(f"{OUT}/01_Compteur_0_15/schemas/schema_compteur_0_15.svg",
              "Exercice 1 : compteur synchrone de 0 à 15",
              "compteur_0_15",
              [RST_BAS, CLK],
              [("q[3..0]", "LED3..LED0", 4)],
              ["Compteur 4 bits", "0, 1, 2 … 15, 0 …", "+1 à chaque front de clk"])

# Exercice 2
schema_simple(f"{OUT}/02_Compteur_0_9/schemas/schema_compteur_0_9.svg",
              "Exercice 2 : compteur synchrone de 0 à 9",
              "compteur_0_9",
              [RST_BAS, CLK],
              [("q[3..0]", "LED3..LED0", 4)],
              ["Compteur modulo 10", "0, 1, 2 … 9, 0 …", "+1 à chaque front de clk"])

# Exercice 4 : schema de la photo du tableau
schema_simple(f"{OUT}/04_MAE/schemas/schema_ex_mae.svg",
              "Exercice 4 : machine à états ex_mae",
              "ex_mae",
              [("rst", "SW3 · actif haut", None), CLK, ("in1", "SW0", None), ("in2", "SW1", None)],
              [("out1", "LED0", None)],
              ["Machine à états (Moore)", "etat1 : out1 = 0", "etat2 : out1 = 1"])


# --------------------------------------------------------------------------
# Exercice 3 : diviseur + compteur
# --------------------------------------------------------------------------
def ex3():
    W, TOP = 1280, 140
    BOX_X, BOX_W, BOX_H = 400, 560, 290
    H = TOP + BOX_H + 40 + 22 * 2 + 10
    s = Svg(W, H)
    titre(s, "Exercice 3 : compteur synchrone de 0 à 9 cadencé à 1 s")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "compteur_0_9_1s")
    generique(s, BOX_X + 16, TOP + 28, "generic max = 50 000 000 (1 s)")
    y_r, y_c = TOP + 75, TOP + 147
    entree(s, y_r, BOX_X, "rst", "KEY0 · actif bas")
    horloge(s, TOP - 5, y_c, BOX_X)
    # sous-blocs
    yb, hb = TOP + 105, 100
    s.bloc(BOX_X + 50, yb, 175, hb, [("Diviseur", ""), ("compte jusqu'à max", ""), ("cpt_div", "")])
    s.bloc(BOX_X + 345, yb, 175, hb, [("Compteur 0-9", ""), ("avance si en = 1", ""), ("cpt", "")])
    ym = yb + hb / 2
    s.line(BOX_X + 225, ym, BOX_X + 345, ym)
    s.text(BOX_X + 285, ym - 10, "en", size=17, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(BOX_X + 285, ym + 22, "1 cycle / s", size=13, anchor="middle", fill=GRIS, style="italic")
    s.line(BOX_X + 520, ym, BOX_X + BOX_W, ym, arrow=False)
    sortie(s, ym, BOX_X + BOX_W, "q[3..0]", "LED3..LED0", 4, longueur=120)
    s.text(BOX_X + BOX_W / 2, TOP + BOX_H - 18, "clk et rst sont reliés aux deux blocs (une seule horloge, pas d'horloge dérivée)",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, [NOTE_PIED])
    s.save(f"{OUT}/03_Compteur_0_9_1s/schemas/schema_compteur_0_9_1s.svg")


# --------------------------------------------------------------------------
# Exercice 5 : synchro + MAE + timer + compteur
# --------------------------------------------------------------------------
def ex5():
    W, TOP = 1440, 140
    BOX_X, BOX_W, BOX_H = 400, 800, 400
    H = TOP + BOX_H + 40 + 22 * 2 + 10
    s = Svg(W, H)
    titre(s, "Exercice 5 : compteur incrémenté par le bouton go, anti-rebond 20 ms")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "compteur_antirebond")
    generique(s, BOX_X + 16, TOP + 28, "generic duree = 1 000 000 (20 ms)")
    entree(s, TOP + 75, BOX_X, "rst", "KEY0 · actif bas")
    horloge(s, TOP - 5, TOP + 147, BOX_X)
    y_go = TOP + 285
    entree(s, y_go, BOX_X, "go", "KEY1 · actif bas")
    # sous-blocs
    hb = 96
    xs, ws = BOX_X + 40, 150     # synchro
    xm, wm = BOX_X + 290, 190    # MAE
    xc, wc = BOX_X + 590, 165    # compteur
    s.bloc(xs, y_go - hb / 2, ws, hb, [("Synchro", ""), ("2 bascules", ""), ("+ inversion", "")])
    s.bloc(xm, y_go - hb / 2, wm, hb, [("MAE", ""), ("etat1 … etat4", ""), ("machine de Moore", "")])
    s.bloc(xc, y_go - hb / 2, wc, hb, [("Compteur", ""), ("4 bits", ""), ("+1 si go_compte", "")])
    yt, ht = TOP + 70, 90
    s.bloc(xm, yt, wm, ht, [("Timer 20 ms", ""), ("cpt_tempo", "")])
    # liaisons
    s.line(xs + ws, y_go, xm, y_go)
    s.text((xs + ws + xm) / 2, y_go - 10, "appui", size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.line(xm + wm, y_go, xc, y_go)
    s.text((xm + wm + xc) / 2, y_go - 10, "go_compte", size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text((xm + wm + xc) / 2, y_go + 22, "1 cycle (20 ns)", size=13, anchor="middle", fill=GRIS, style="italic")
    xl, xf = xm + 55, xm + wm - 55
    s.line(xl, y_go - hb / 2, xl, yt + ht)
    s.text(xl - 8, (y_go - hb / 2 + yt + ht) / 2 + 5, "lance_tempo", size=15, anchor="end", weight="bold", fill=BLEU_FONCE)
    s.line(xf, yt + ht, xf, y_go - hb / 2)
    s.text(xf + 8, (y_go - hb / 2 + yt + ht) / 2 + 5, "fin_tempo", size=15, weight="bold", fill=BLEU_FONCE)
    s.line(xc + wc, y_go, BOX_X + BOX_W, y_go, arrow=False)
    sortie(s, y_go, BOX_X + BOX_W, "dout[3..0]", "LED3..LED0", 4, longueur=120)
    s.text(BOX_X + BOX_W / 2, TOP + BOX_H - 18, "clk et rst sont reliés à tous les blocs synchrones",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, [NOTE_PIED])
    s.save(f"{OUT}/05_Compteur_antirebond/schemas/schema_compteur_antirebond.svg")


# --------------------------------------------------------------------------
# Exercice 6 : SOPC Nios II
# --------------------------------------------------------------------------
def ex6():
    W, TOP = 1680, 150
    BOX_X, BOX_W = 400, 1000
    IX, IW, IY = BOX_X + 175, 650, TOP + 70           # systeme mon_sopc (instance u0)
    hb, wb = 100, 190
    xs = [IX + 30, IX + 230, IX + 430]
    y_haut = IY + 40
    y_bus = y_haut + hb + 60
    y_bas = y_bus + 50
    IH = y_bas + hb + 50 - IY
    BOX_H = IY + IH + 40 - TOP
    y_pc = TOP + BOX_H + 45
    H = y_pc + 62 + 35 + 22 * 3 + 18
    MONO = "'DejaVu Sans Mono', 'Courier New', monospace"
    s = Svg(W, H)
    titre(s, "Exercice 6 : SOPC sopc_compteur (Nios II, Platform Designer)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "sopc_compteur", "top-level : sopc_compteur.vhd (ou sopc_compteur.bdf)")
    # systeme genere par Platform Designer
    s.rect(IX, IY, IW, IH, fill="#f5f8fd", stroke=BLEU_FONCE, width=2, rx=6, dash="8,5")
    s.text(IX + 4, IY - 10, "u0 : mon_sopc", size=18, weight="bold", fill=BLEU_FONCE, family=MONO)
    s.text(IX + IW, IY - 10, "système Platform Designer (mon_sopc.qsys)", size=13, anchor="end", fill=GRIS, style="italic")

    def port_g(y, nom):   # nom de port de mon_sopc, cote gauche
        s.text(IX - 8, y - 8, nom, size=14, anchor="end", weight="bold", fill=BLEU_FONCE, family=MONO)

    # horloge
    y_clk, y_rst = y_haut + 25, y_haut + 75
    r, y_c = 30, TOP - 5
    s.add(f'<circle cx="{X_CLK}" cy="{y_c}" r="{r}" fill="#fff" stroke="{NOIR}" stroke-width="2.5"/>')
    s.add(f'<circle cx="{X_CLK}" cy="{y_c}" r="{r + 5}" fill="none" stroke="{NOIR}" stroke-width="1.2" opacity="0.5"/>')
    s.text(X_CLK, y_c + 7, "clk", size=20, anchor="middle", weight="bold")
    s.text(X_CLK, y_c - r - 14, "FPGA_CLK1_50 · 50 MHz", size=14, anchor="middle", fill=GRIS)
    s.path(f"M {X_CLK},{y_c + r} L {X_CLK},{y_clk} L {IX},{y_clk}")
    s.path(f"M {IX},{y_clk - 9} L {IX + 14},{y_clk} L {IX},{y_clk + 9}", arrow=False, width=2)
    port_g(y_clk, "clk_clk")
    # reset force a '1'
    s.text(BOX_X + 14, y_rst + 6, "'1'", size=17, weight="bold")
    s.line(BOX_X + 44, y_rst, IX, y_rst)
    port_g(y_rst, "reset_reset_n")
    s.text(BOX_X + 12, y_rst + 28, "reset inactif", size=12, fill=GRIS, style="italic")
    s.text(BOX_X + 12, y_rst + 44, "(les 2 KEY sont pris)", size=12, fill=GRIS, style="italic")
    # composants
    s.bloc(xs[0], y_haut, wb, hb, [("cpu", ""), ("Nios II/e", "jaune"), ("CPU 32 bits économique", "")])
    s.bloc(xs[1], y_haut, wb, hb, [("onchip_ram", ""), ("20 ko (20 480 octets)", "jaune"), ("reset + exception vector", "")])
    s.bloc(xs[2], y_haut, wb, hb, [("sysid", ""), ("System ID", ""), ("identifiant du système", "")])
    s.bloc(xs[0], y_bas, wb, hb, [("boutons", ""), ("PIO 2 bits", "jaune"), ("entrée", "")])
    s.bloc(xs[1], y_bas, wb, hb, [("jtag_uart", ""), ("IRQ 16", "jaune"), ("liaison avec le PC", "")])
    s.bloc(xs[2], y_bas, wb, hb, [("leds", ""), ("PIO 8 bits", "jaune"), ("sortie", "")])
    # bus Avalon
    s.rect(xs[0], y_bus - 12, xs[2] + wb - xs[0], 24, fill="#c9d9ee", stroke=BLEU_FONCE, width=1.5, rx=5)
    for x in xs:
        s.line(x + wb / 2, y_haut + hb, x + wb / 2, y_bus - 12, arrow=False, color=BLEU_FONCE, width=3)
        s.line(x + wb / 2, y_bus + 12, x + wb / 2, y_bas, arrow=False, color=BLEU_FONCE, width=3)
    s.text((xs[0] + xs[1] + wb) / 2, y_bus + 5, "bus Avalon-MM", size=13, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(IX + 14, IY + IH - 28, "clk_0 (50 MHz) : horloge et reset", size=13, fill=GRIS, style="italic")
    s.text(IX + 14, IY + IH - 11, "distribués à tous les composants", size=13, fill=GRIS, style="italic")
    # boutons
    y_io = y_bas + hb / 2
    s.line(X_DEP, y_io, xs[0], y_io)
    s.text(X_DEP + 4, y_io - 9, "boutons[1..0]", size=19, weight="bold")
    s.text(X_DEP + 4, y_io + 21, "KEY1, KEY0 · actifs bas", size=14, fill=GRIS)
    bus_marque(s, BOX_X + 26, y_io, 2)
    port_g(y_io, "boutons_export")
    # leds
    s.line(xs[2] + wb, y_io, BOX_X + BOX_W, y_io, arrow=False)
    s.text(IX + IW + 8, y_io - 8, "leds_export", size=14, weight="bold", fill=BLEU_FONCE, family=MONO)
    bus_marque(s, BOX_X + BOX_W - 28, y_io, 8)
    sortie(s, y_io, BOX_X + BOX_W, "leds[7..0]", "LED7..LED0", None, longueur=110)
    # PC hote
    xj = xs[1] + wb / 2
    s.line(xj, y_bas + hb, xj, y_pc, arrow=True, dash="7,5")
    s.add(f'<polygon points="{xj - 5.5},{y_bas + hb + 9} {xj},{y_bas + hb} {xj + 5.5},{y_bas + hb + 9}" fill="{NOIR}"/>')
    s.rect(xj - 200, y_pc, 400, 62, fill=BLEU_CLAIR, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xj, y_pc + 26, "PC hôte : Nios II SBT (projet test_compteur)", size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xj, y_pc + 48, "câble USB-Blaster II (JTAG) : téléchargement, console, debug", size=13, anchor="middle", fill=GRIS)
    pied(s, [NOTE_PIED + " En bleu, police fixe : noms des ports générés par Platform Designer.",
             "Programme C : aucun bouton appuyé → compteur + 1 chaque seconde ; KEY0 appuyé → comptage bloqué ; KEY1 appuyé → remise à 0.",
             "Les noms dans les blocs (cpu, onchip_ram, boutons, leds…) sont les noms des composants dans Platform Designer : system.h en tire BOUTONS_BASE et LEDS_BASE."])
    s.save(f"{OUT}/06_SOPC_compteur/schemas/schema_sopc_compteur.svg")


# --------------------------------------------------------------------------
# Partie 3 : composant proprietaire avalon_pwm
# --------------------------------------------------------------------------
MONO = "'DejaVu Sans Mono', 'Courier New', monospace"


def fleche_double(s, x1, y1, x2, y2, color=NOIR, width=2.2):
    s.add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{width}" '
          f'marker-start="url(#fl)" marker-end="url(#fl)"/>')


def ex7_composant():
    W, TOP = 1560, 150
    BOX_X, BOX_W, BOX_H = 440, 790, 440
    H = TOP + BOX_H + 40 + 22 * 3 + 10
    s = Svg(W, H)
    titre(s, "Partie 3 : composant propriétaire avalon_pwm (esclave Avalon-MM)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "avalon_pwm", "src/avalon_pwm.vhd · instance avalon_pwm_0 dans mon_sopc")
    ys = {"address": TOP + 55, "writedata": TOP + 120, "chipselect": TOP + 185, "write_n": TOP + 250, "readdata": TOP + 315}
    entree(s, ys["address"], BOX_X, "address[1..0]", "mot 0, 1 ou 2", 2)
    entree(s, ys["writedata"], BOX_X, "writedata[31..0]", "donnée écrite par le Nios II", 32)
    entree(s, ys["chipselect"], BOX_X, "chipselect", "composant sélectionné", None)
    entree(s, ys["write_n"], BOX_X, "write_n", "écriture, active à 0", None)
    y_rd = ys["readdata"]
    s.line(BOX_X, y_rd, X_DEP, y_rd)
    s.text(X_DEP + 4, y_rd - 9, "readdata[31..0]", size=19, weight="bold")
    s.text(X_DEP + 4, y_rd + 21, "relecture des registres", size=14, fill=GRIS)
    bus_marque(s, BOX_X - 45, y_rd, 32)
    y_clk, y_rst = TOP + 375, TOP + 415
    horloge(s, TOP - 5, y_clk, BOX_X, note="clk_0 · 50 MHz")
    entree(s, y_rst, BOX_X, "reset_n", "reset actif bas", None)
    # sous-blocs
    yb, hb = TOP + 30, 310
    xi, wi = BOX_X + 50, 175
    xr, wr = BOX_X + 300, 200
    xf, wf = BOX_X + 575, 175
    s.bloc(xi, yb, wi, hb, [("Interface", ""), ("bus Avalon", ""), ("", ""), ("process_write", "jaune"), ("process_read", "jaune")])
    s.rect(xr, yb, wr, hb, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xr + wr / 2, yb + 30, "Registres", size=18, anchor="middle", weight="bold", fill="#fff")
    regs = [("freq", "adresse +0 · 32 bits"), ("duty", "adresse +4 · 32 bits"), ("control", "adresse +8 · 2 bits")]
    yr = []
    for i, (n, note) in enumerate(regs):
        y = yb + 55 + i * 82
        s.rect(xr + 18, y, wr - 36, 62, fill="#fff", stroke=BLEU_FONCE, width=1.5, rx=4)
        s.text(xr + wr / 2, y + 27, n, size=18, anchor="middle", weight="bold", fill=BLEU_FONCE, family=MONO)
        s.text(xr + wr / 2, y + 49, note, size=12, anchor="middle", fill=GRIS)
        yr.append(y + 31)
    s.bloc(xf, yb, wf, hb, [("Partie", ""), ("fonctionnelle", ""), ("", ""), ("compteur 0 → freq", "jaune"), ("compare à duty", "jaune")])
    for y in yr:
        fleche_double(s, xi + wi, y, xr + 18, y)
        s.line(xr + wr - 18, y, xf, y)
    y_out = yb + hb / 2
    s.line(xf + wf, y_out, BOX_X + BOX_W, y_out, arrow=False)
    sortie(s, y_out, BOX_X + BOX_W, "out_pwm", "exportée : pwm_export", None, longueur=120)
    s.text(BOX_X + BOX_W / 2, TOP + BOX_H - 16, "clk et reset_n sont reliés à tous les process synchrones",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, ["À gauche : signaux du bus Avalon, reconnus par Platform Designer grâce à leur nom (même découpage que le synoptique du sujet).",
             "Période = (freq + 1) cycles de 20 ns ; sortie à 1 pendant duty cycles ; control : bit 0 = marche, bit 1 = comptage.",
             "Exemple : freq = 1023, duty = 512, control = 3 → 48,83 kHz, rapport cyclique 50 %."])
    s.save(f"{OUT}/07_PWM_avalon/schemas/schema_avalon_pwm.svg")


def ex7_sopc():
    W, TOP = 1960, 150
    BOX_X, BOX_W = 400, 1220
    IX, IW, IY = BOX_X + 175, 880, TOP + 70
    hb, wb = 100, 185
    xs = [IX + 30, IX + 240, IX + 450, IX + 665]
    y_haut = IY + 40
    y_bus = y_haut + hb + 60
    y_bas = y_bus + 50
    IH = y_bas + hb + 50 - IY
    BOX_H = IY + IH + 40 - TOP
    y_pc = TOP + BOX_H + 45
    H = y_pc + 62 + 35 + 22 * 3 + 18
    s = Svg(W, H)
    titre(s, "Partie 3 : SOPC sopc_pwm (mon_sopc + composant avalon_pwm)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "sopc_pwm", "top-level : sopc_pwm.vhd")
    s.rect(IX, IY, IW, IH, fill="#f5f8fd", stroke=BLEU_FONCE, width=2, rx=6, dash="8,5")
    s.text(IX + 4, IY - 10, "u0 : mon_sopc", size=18, weight="bold", fill=BLEU_FONCE, family=MONO)
    s.text(IX + IW, IY - 10, "système Platform Designer (mon_sopc.qsys)", size=13, anchor="end", fill=GRIS, style="italic")

    def port_g(y, nom):
        s.text(IX - 8, y - 8, nom, size=14, anchor="end", weight="bold", fill=BLEU_FONCE, family=MONO)

    def port_d(y, nom):
        s.text(IX + IW + 8, y - 8, nom, size=14, weight="bold", fill=BLEU_FONCE, family=MONO)

    y_clk, y_rst = y_haut + 25, y_haut + 75
    r, y_c = 30, TOP - 5
    s.add(f'<circle cx="{X_CLK}" cy="{y_c}" r="{r}" fill="#fff" stroke="{NOIR}" stroke-width="2.5"/>')
    s.add(f'<circle cx="{X_CLK}" cy="{y_c}" r="{r + 5}" fill="none" stroke="{NOIR}" stroke-width="1.2" opacity="0.5"/>')
    s.text(X_CLK, y_c + 7, "clk", size=20, anchor="middle", weight="bold")
    s.text(X_CLK, y_c - r - 14, "FPGA_CLK1_50 · 50 MHz", size=14, anchor="middle", fill=GRIS)
    s.path(f"M {X_CLK},{y_c + r} L {X_CLK},{y_clk} L {IX},{y_clk}")
    s.path(f"M {IX},{y_clk - 9} L {IX + 14},{y_clk} L {IX},{y_clk + 9}", arrow=False, width=2)
    port_g(y_clk, "clk_clk")
    s.text(BOX_X + 14, y_rst + 6, "'1'", size=17, weight="bold")
    s.line(BOX_X + 44, y_rst, IX, y_rst)
    port_g(y_rst, "reset_reset_n")
    s.text(BOX_X + 12, y_rst + 28, "reset inactif", size=12, fill=GRIS, style="italic")
    s.text(BOX_X + 12, y_rst + 44, "(les 2 KEY sont pris)", size=12, fill=GRIS, style="italic")
    # composants
    s.bloc(xs[0], y_haut, wb, hb, [("cpu", ""), ("Nios II/e", "jaune"), ("CPU 32 bits économique", "")])
    s.bloc(xs[1], y_haut, wb, hb, [("onchip_ram", ""), ("20 ko", "jaune"), ("reset + exception vector", "")])
    s.bloc(xs[2], y_haut, wb, hb, [("sysid", ""), ("System ID", ""), ("identifiant du système", "")])
    s.bloc(xs[3], y_haut, wb, hb, [("leds", ""), ("PIO 8 bits", "jaune"), ("sortie", "")])
    s.bloc(xs[0], y_bas, wb, hb, [("boutons", ""), ("PIO 2 bits", "jaune"), ("entrée", "")])
    s.bloc(xs[1], y_bas, wb, hb, [("jtag_uart", ""), ("IRQ 16", "jaune"), ("liaison avec le PC", "")])
    # composant proprietaire, mis en evidence
    xp = xs[3]
    s.rect(xp - 6, y_bas - 6, wb + 12, hb + 12, fill="none", stroke=JAUNE, width=3, rx=11)
    s.bloc(xp, y_bas, wb, hb, [("avalon_pwm_0", ""), ("composant propriétaire", "jaune"), ("freq · duty · control", "")])
    s.rect(xs[0], y_bus - 12, xs[3] + wb - xs[0], 24, fill="#c9d9ee", stroke=BLEU_FONCE, width=1.5, rx=5)
    for x in xs:
        s.line(x + wb / 2, y_haut + hb, x + wb / 2, y_bus - 12, arrow=False, color=BLEU_FONCE, width=3)
    for x in (xs[0], xs[1], xs[3]):
        s.line(x + wb / 2, y_bus + 12, x + wb / 2, y_bas, arrow=False, color=BLEU_FONCE, width=3)
    s.text((xs[1] + xs[2] + wb) / 2, y_bus + 5, "bus Avalon-MM", size=13, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(IX + 14, IY + IH - 28, "clk_0 (50 MHz) : horloge et reset", size=13, fill=GRIS, style="italic")
    s.text(IX + 14, IY + IH - 11, "distribués à tous les composants", size=13, fill=GRIS, style="italic")
    # boutons
    y_io = y_bas + hb / 2
    s.line(X_DEP, y_io, xs[0], y_io)
    s.text(X_DEP + 4, y_io - 9, "boutons[1..0]", size=19, weight="bold")
    s.text(X_DEP + 4, y_io + 21, "KEY1, KEY0 · actifs bas", size=14, fill=GRIS)
    bus_marque(s, BOX_X + 26, y_io, 2)
    port_g(y_io, "boutons_export")
    # leds[6..0]
    y_l = y_haut + hb / 2
    s.line(xs[3] + wb, y_l, BOX_X + BOX_W, y_l, arrow=False)
    port_d(y_l, "leds_export")
    s.text(IX + IW + 8, y_l + 20, "bit 7 non relié", size=12, fill=GRIS, style="italic")
    bus_marque(s, BOX_X + BOX_W - 22, y_l, 7)
    sortie(s, y_l, BOX_X + BOX_W, "leds[6..0]", "LED6..LED0", None, longueur=110)
    # pwm -> LED7 et GPIO_0[0]
    xj = BOX_X + BOX_W - 40
    s.line(xp + wb, y_io, xj, y_io, arrow=False)
    port_d(y_io, "pwm_export")
    s.add(f'<circle cx="{xj}" cy="{y_io}" r="5" fill="{NOIR}"/>')
    for dy, nom, note in ((-30, "leds[7]", "LED7 : luminosité"), (30, "gpio_pwm", "GPIO_0[0] · JP1 broche 1")):
        s.path(f"M {xj},{y_io} L {xj},{y_io + dy} L {BOX_X + BOX_W},{y_io + dy}", arrow=False)
        sortie(s, y_io + dy, BOX_X + BOX_W, nom, note, None, longueur=110)
    # PC hote
    xjt = xs[1] + wb / 2
    s.line(xjt, y_bas + hb, xjt, y_pc, arrow=True, dash="7,5")
    s.add(f'<polygon points="{xjt - 5.5},{y_bas + hb + 9} {xjt},{y_bas + hb} {xjt + 5.5},{y_bas + hb + 9}" fill="{NOIR}"/>')
    s.rect(xjt - 200, y_pc, 400, 62, fill=BLEU_CLAIR, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xjt, y_pc + 26, "PC hôte : Nios II SBT (projet test_pwm)", size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xjt, y_pc + 48, "câble USB-Blaster II (JTAG) : téléchargement, console, debug", size=13, anchor="middle", fill=GRIS)
    pied(s, [NOTE_PIED + " En bleu, police fixe : noms des ports générés par Platform Designer.",
             "Encadré orange : le composant ajouté à mon_sopc dans la partie 3. Le Nios II écrit freq, duty et control (AVALON_PWM_0_BASE + 0, + 4, + 8).",
             "Programme test_pwm : KEY1 → rapport cyclique + 1/8, KEY0 → − 1/8, les deux → mode lent (1 Hz) ou rapide (48,83 kHz)."])
    s.save(f"{OUT}/07_PWM_avalon/schemas/schema_sopc_pwm.svg")



# --------------------------------------------------------------------------
# BE : acquisition du cap (avalon_compas / gestion_compas)
# --------------------------------------------------------------------------
def ex8_composant():
    W, TOP = 1660, 150
    BOX_X, BOX_W, BOX_H = 440, 900, 500
    H = TOP + BOX_H + 40 + 22 * 3 + 10
    s = Svg(W, H)
    titre(s, "BE : composant avalon_compas (acquisition du cap, esclave Avalon-MM)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "avalon_compas", "src/avalon_compas.vhd + src/gestion_compas.vhd · instance avalon_compas_0")
    ys = {"address": TOP + 50, "writedata": TOP + 110, "chipselect": TOP + 170, "write_n": TOP + 230, "readdata": TOP + 290}
    entree(s, ys["address"], BOX_X, "address[1..0]", "mot 0 ou 1", 2)
    entree(s, ys["writedata"], BOX_X, "writedata[31..0]", "donnée écrite par le Nios II", 32)
    entree(s, ys["chipselect"], BOX_X, "chipselect", "composant sélectionné", None)
    entree(s, ys["write_n"], BOX_X, "write_n", "écriture, active à 0", None)
    y_rd = ys["readdata"]
    s.line(BOX_X, y_rd, X_DEP, y_rd)
    s.text(X_DEP + 4, y_rd - 9, "readdata[31..0]", size=19, weight="bold")
    s.text(X_DEP + 4, y_rd + 21, "relecture des registres", size=14, fill=GRIS)
    bus_marque(s, BOX_X - 45, y_rd, 32)
    y_pwm = TOP + 370
    entree(s, y_pwm, BOX_X, "in_pwm_compas", "boussole : 1 ms + 100 µs/degré", None)
    y_clk, y_rst = TOP + 430, TOP + 475
    horloge(s, TOP - 5, y_clk, BOX_X, note="clk_0 · 50 MHz")
    entree(s, y_rst, BOX_X, "reset_n", "reset actif bas", None)
    # sous-blocs
    yb, hb = TOP + 28, 300
    xi, wi = BOX_X + 45, 160
    xr, wr = BOX_X + 260, 215
    xf, wf = BOX_X + 585, 300
    s.bloc(xi, yb, wi, hb, [("Interface", ""), ("bus Avalon", ""), ("", ""), ("process_write", "jaune"), ("process_read", "jaune")])
    s.rect(xr, yb, wr, hb, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xr + wr / 2, yb + 30, "Registres", size=18, anchor="middle", weight="bold", fill="#fff")
    regs = [("config", "+0 · R/W", "b2 start_stop · b1 continu · b0 raz_n"), ("compas", "+4 · lecture", "b9 data_valid · b8..b0 data_compas")]
    yr = []
    for i, (n, adr, bits) in enumerate(regs):
        y = yb + 60 + i * 115
        s.rect(xr + 14, y, wr - 28, 90, fill="#fff", stroke=BLEU_FONCE, width=1.5, rx=4)
        s.text(xr + wr / 2, y + 28, n, size=18, anchor="middle", weight="bold", fill=BLEU_FONCE, family=MONO)
        s.text(xr + wr / 2, y + 50, adr, size=12, anchor="middle", fill=GRIS)
        s.text(xr + wr / 2, y + 72, bits, size=11, anchor="middle", fill=GRIS)
        yr.append(y + 45)
    # gestion_compas
    s.rect(xf, yb, wf, hb, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xf + wf / 2, yb + 28, "u_compas : gestion_compas", size=17, anchor="middle", weight="bold", fill="#fff", family=MONO)
    sous = [("synchro", "2 bascules + fronts"), ("top 1 s", "cpt_1s → out_1s"), ("MAE", "etat1 … etat4"), ("mesure", "pas de 100 µs → cap")]
    for i, (n, d) in enumerate(sous):
        x = xf + 14 + (i % 2) * 140
        y = yb + 50 + (i // 2) * 120
        s.rect(x, y, 132, 100, fill="#fff", stroke=BLEU_FONCE, width=1.5, rx=4)
        s.text(x + 66, y + 40, n, size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
        s.text(x + 66, y + 64, d, size=12, anchor="middle", fill=GRIS)
    # liaisons
    for y in yr:
        fleche_double(s, xi + wi, y, xr + 14, y)
    s.line(xr + wr - 14, yr[0], xf, yr[0])
    s.text((xr + wr + xf) / 2 - 7, yr[0] - 8, "raz_n, continu,", size=11, anchor="middle", fill=BLEU_FONCE)
    s.text((xr + wr + xf) / 2 - 7, yr[0] + 18, "start_stop", size=11, anchor="middle", fill=BLEU_FONCE)
    s.line(xf, yr[1], xr + wr - 14, yr[1])
    s.text((xr + wr + xf) / 2 - 7, yr[1] - 8, "data_valid,", size=11, anchor="middle", fill=BLEU_FONCE)
    s.text((xr + wr + xf) / 2 - 7, yr[1] + 18, "data_compas", size=11, anchor="middle", fill=BLEU_FONCE)
    # entree pwm vers gestion_compas
    xin = xf + 80
    s.path(f"M {BOX_X},{y_pwm} L {xin},{y_pwm} L {xin},{yb + hb}")
    # sortie out_1s
    y_out = yb + hb / 2
    s.line(xf + wf, y_out, BOX_X + BOX_W, y_out, arrow=False)
    sortie(s, y_out, BOX_X + BOX_W, "out_1s", "top seconde (exporté)", None, longueur=100)
    s.text(BOX_X + BOX_W / 2 + 120, TOP + BOX_H - 16, "clk et reset_n sont reliés à tous les process synchrones ; raz_n = config(0)",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, ["Cap = (durée à 1 de in_pwm_compas − 1 ms) / 100 µs, arrondi au degré ; mesure rejetée au-delà de 51,1 ms.",
             "Mode continu (config = 3) : une mesure par seconde. Mode monocoup : config = 5 lance une mesure, config = 1 remet data_valid à 0.",
             "Conduit exporté « compas » : ports compas_in_pwm et compas_out_1s du système mon_sopc."])
    s.save(f"{OUT}/08_BE_compas/schemas/schema_avalon_compas.svg")


def ex8_gestion():
    """Schema du module gestion_compas, sur le modele du schema du tableau (cap.vhd)."""
    W, TOP = 1640, 150
    BOX_X, BOX_W, BOX_H = 440, 810, 480
    pied_l = ["Dans le SOPC : raz_n, continu et start_stop viennent du registre config (b0, b1, b2) ;",
              "data_valid et data_compas sont relus dans le registre compas (b9 et b8..b0).",
              "in_pwm_compas : boussole simulée par avalon_pwm_0 (liaison interne si SW0 = 1, fil JP1 broche 1 → 2 si SW0 = 0) ; out_1s : GPIO_0[2]."]
    H = TOP + BOX_H + 40 + 22 * len(pied_l) + 10
    s = Svg(W, H)
    titre(s, "BE : module gestion_compas (acquisition du cap)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "gestion_compas", "src/gestion_compas.vhd · « cap.vhd » sur le schéma du tableau")
    generique(s, BOX_X + 16, TOP + 28, "generic N_100US = 5000 (100 µs) · N_1S = 50 000 000 (1 s)")
    # entrees, dans l'ordre du schema du tableau
    y_raz, y_clk, y_pwm, y_cont, y_ss = TOP + 60, TOP + 130, TOP + 225, TOP + 320, TOP + 405
    entree(s, y_raz, BOX_X, "raz_n", "config b0 · actif à 0")
    horloge(s, TOP - 5, y_clk, BOX_X, note="clk_0 · 50 MHz", nom="clk_50M")
    entree(s, y_pwm, BOX_X, "in_pwm_compas", "boussole simulée (PWM)")
    entree(s, y_cont, BOX_X, "continu", "config b1 · 1 = continu")
    entree(s, y_ss, BOX_X, "start_stop", "config b2 · monocoup")
    # sous-blocs
    x1, w1 = BOX_X + 40, 150      # synchro
    x2, w2 = BOX_X + 300, 200     # top 1 s + MAE
    x3, w3 = BOX_X + 600, 170     # mesure + sortie
    s.bloc(x1, y_pwm - 45, w1, 90, [("Synchro", ""), ("2 bascules", ""), ("+ front montant", "")])
    s.bloc(x1, y_ss - 45, w1, 90, [("start_stop", ""), ("fronts ↑ et ↓", "")])
    y_t1, h_t1 = TOP + 50, 80
    s.bloc(x2, y_t1, w2, h_t1, [("Top 1 s", ""), ("cpt_1s", "")])
    y_mae, h_mae = TOP + 190, 260
    s.bloc(x2, y_mae, w2, h_mae, [("MAE", ""), ("etat1 : attente", ""), ("etat2 : attente front", ""),
                                  ("etat3 : mesure", ""), ("etat4 : fin", ""), ("ep / es, signal etat", "jaune")])
    y_mes, h_mes = TOP + 180, 100
    s.bloc(x3, y_mes, w3, h_mes, [("Mesure", ""), ("prediv : 100 µs", ""), ("nb_pas ≤ 511", "")])
    y_so, h_so = TOP + 335, 115
    s.bloc(x3, y_so, w3, h_so, [("Sortie", ""), ("cap = nb_pas − 10", ""), ("valid = 1 en etat4", ""), ("= 0 si start_stop ↓", "")])
    # liaisons internes
    s.line(BOX_X, y_pwm, x1, y_pwm)
    s.line(BOX_X, y_ss, x1, y_ss)
    s.line(BOX_X, y_cont, x2, y_cont)
    xm = (x1 + w1 + x2) / 2
    s.line(x1 + w1, y_pwm, x2, y_pwm)
    s.text(xm, y_pwm - 9, "front_montant,", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm, y_pwm + 19, "pwm_s2", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.line(x1 + w1, y_ss, x2, y_ss)
    s.text(xm, y_ss - 9, "start_monte,", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm, y_ss + 19, "start_descend", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.line(x2 + w2 / 2, y_t1 + h_t1, x2 + w2 / 2, y_mae)
    s.text(x2 + w2 / 2 + 8, (y_t1 + h_t1 + y_mae) / 2 + 5, "top_1s", size=13, weight="bold", fill=BLEU_FONCE)
    xm2 = (x2 + w2 + x3) / 2
    y_a = y_mes + h_mes / 2
    s.line(x2 + w2, y_a, x3, y_a)
    s.text(xm2, y_a - 9, "etat3 :", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm2, y_a + 19, "compter", size=12, anchor="middle", fill=GRIS, style="italic")
    s.line(x3 + w3 / 2, y_mes + h_mes, x3 + w3 / 2, y_so)
    s.text(x3 + w3 / 2 + 8, (y_mes + h_mes + y_so) / 2 + 5, "nb_pas", size=13, weight="bold", fill=BLEU_FONCE)
    y_b = y_so + h_so / 2
    s.line(x2 + w2, y_b, x3, y_b)
    s.text(xm2, y_b - 9, "etat4 :", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm2, y_b + 19, "mémoriser", size=12, anchor="middle", fill=GRIS, style="italic")
    # sorties (data_valid au-dessus de data_compas comme sur le tableau)
    y_1s = y_t1 + h_t1 / 2
    s.line(x2 + w2, y_1s, BOX_X + BOX_W, y_1s, arrow=False)
    sortie(s, y_1s, BOX_X + BOX_W, "out_1s", "top seconde (1 cycle)", None)
    y_dv, y_dc = y_so + 30, y_so + h_so - 30
    s.line(x3 + w3, y_dv, BOX_X + BOX_W, y_dv, arrow=False)
    sortie(s, y_dv, BOX_X + BOX_W, "data_valid", "compas b9", None)
    s.line(x3 + w3, y_dc, BOX_X + BOX_W, y_dc, arrow=False)
    sortie(s, y_dc, BOX_X + BOX_W, "data_compas[8..0]", "compas b8..b0 · 0 à 359°", 9)
    s.text(BOX_X + BOX_W / 2, TOP + BOX_H - 14, "clk_50M et raz_n sont reliés à tous les process synchrones",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, pied_l)
    s.save(f"{OUT}/08_BE_compas/schemas/schema_gestion_compas.svg")


def ex8_mae():
    W, H = 1300, 760
    s = Svg(W, H)
    titre(s, "BE : machine à états de gestion_compas")
    R = 70
    pos = {1: (260, 230), 2: (1040, 230), 3: (1040, 560), 4: (260, 560)}
    noms = {1: ("etat1", "attente"), 2: ("etat2", "attente front"), 3: ("etat3", "mesure"), 4: ("etat4", "fin")}
    sorties = {1: "", 2: "prediv = N/2, nb_pas = 0", 3: "nb_pas + 1 tous les 100 µs", 4: "cap mémorisé, data_valid = 1"}
    for k, (x, y) in pos.items():
        s.add(f'<circle cx="{x}" cy="{y}" r="{R}" fill="{BLEU}" stroke="{BLEU_FONCE}" stroke-width="2.5"/>')
        s.text(x, y - 4, noms[k][0], size=20, anchor="middle", weight="bold", fill="#fff", family=MONO)
        s.text(x, y + 20, noms[k][1], size=14, anchor="middle", fill="#ffe08a")
        if sorties[k]:
            dy = -R - 14 if k in (1, 2) else R + 26
            s.text(x, y + dy, sorties[k], size=13, anchor="middle", fill=GRIS, style="italic")
    # etat initial
    s.line(80, 230, 260 - R, 230)
    s.text(70, 220, "raz_n = 0", size=14, anchor="end", weight="bold")
    def cond(x, y, lignes, anchor="middle"):
        for i, l in enumerate(lignes):
            s.text(x, y + i * 19, l, size=14, anchor=anchor, fill=BLEU_FONCE, weight="bold" if i == 0 else "normal")
    # 1 -> 2
    s.line(260 + R, 215, 1040 - R, 215)
    cond(650, 172, ["(continu = 1 et top_1s = 1)", "ou (continu = 0 et start_stop passe à 1)"])
    # 2 -> 1 (abandon)
    s.path(f"M {1040 - R + 8},{258} L {260 + R - 8},{258}")
    cond(650, 284, ["continu = 0 et start_stop = 0 (abandon)"])
    # 2 -> 3
    s.line(1040, 230 + R, 1040, 560 - R)
    cond(1060, 390, ["front montant", "de in_pwm_compas"], anchor="start")
    # 3 -> 4
    s.line(1040 - R, 560, 260 + R, 560)
    cond(650, 545, ["in_pwm_compas = 0 (fin de l'impulsion)"])
    # 3 -> 1 (abandon ou trop longue)
    s.path(f"M {1040 - 52},{560 - 47} L {260 + 52},{230 + 47}")
    cond(800, 333, ["abandon (continu = 0 et start_stop = 0)", "ou nb_pas = 511 (impulsion > 51,1 ms)"])
    # 4 -> 1
    s.line(260, 560 - R, 260, 230 + R)
    cond(240, 400, ["toujours", "(1 cycle)"], anchor="end")
    pied(s, ["Sans condition vraie, la machine reste dans son état. data_valid est aussi remis à 0 quand start_stop passe à 0,",
             "et au départ d'une mesure monocoup. Le cap vaut nb_pas − 10 (borné entre 0 et 359)."])
    s.save(f"{OUT}/08_BE_compas/schemas/mae_gestion_compas.svg")


def ex9_composant():
    W, TOP = 1660, 150
    BOX_X, BOX_W, BOX_H = 440, 900, 500
    H = TOP + BOX_H + 40 + 22 * 3 + 10
    s = Svg(W, H)
    titre(s, "BE : composant avalon_anemometre (vitesse du vent, esclave Avalon-MM)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "avalon_anemometre", "src/avalon_anemometre.vhd + src/gestion_anemometre.vhd · instance avalon_anemometre_0")
    ys = {"address": TOP + 50, "writedata": TOP + 110, "chipselect": TOP + 170, "write_n": TOP + 230, "readdata": TOP + 290}
    entree(s, ys["address"], BOX_X, "address[1..0]", "mot 0 ou 1", 2)
    entree(s, ys["writedata"], BOX_X, "writedata[31..0]", "donnée écrite par le Nios II", 32)
    entree(s, ys["chipselect"], BOX_X, "chipselect", "composant sélectionné", None)
    entree(s, ys["write_n"], BOX_X, "write_n", "écriture, active à 0", None)
    y_rd = ys["readdata"]
    s.line(BOX_X, y_rd, X_DEP, y_rd)
    s.text(X_DEP + 4, y_rd - 9, "readdata[31..0]", size=19, weight="bold")
    s.text(X_DEP + 4, y_rd + 21, "relecture des registres", size=14, fill=GRIS)
    bus_marque(s, BOX_X - 45, y_rd, 32)
    y_f = TOP + 370
    entree(s, y_f, BOX_X, "in_freq_anemometre", "anémomètre : 0 à 250 Hz", None)
    y_clk, y_rst = TOP + 430, TOP + 475
    horloge(s, TOP - 5, y_clk, BOX_X, note="clk_0 · 50 MHz")
    entree(s, y_rst, BOX_X, "reset_n", "reset actif bas", None)
    # sous-blocs
    yb, hb = TOP + 28, 300
    xi, wi = BOX_X + 45, 160
    xr, wr = BOX_X + 260, 215
    xf, wf = BOX_X + 585, 300
    s.bloc(xi, yb, wi, hb, [("Interface", ""), ("bus Avalon", ""), ("", ""), ("process_write", "jaune"), ("process_read", "jaune")])
    s.rect(xr, yb, wr, hb, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xr + wr / 2, yb + 30, "Registres", size=18, anchor="middle", weight="bold", fill="#fff")
    regs = [("config", "+0 · R/W", "b2 start_stop · b1 continu · b0 raz_n"), ("code", "+4 · lecture", "b9 data_valid · b7..b0 vitesse")]
    yr = []
    for i, (n, adr, bits) in enumerate(regs):
        y = yb + 60 + i * 115
        s.rect(xr + 14, y, wr - 28, 90, fill="#fff", stroke=BLEU_FONCE, width=1.5, rx=4)
        s.text(xr + wr / 2, y + 28, n, size=18, anchor="middle", weight="bold", fill=BLEU_FONCE, family=MONO)
        s.text(xr + wr / 2, y + 50, adr, size=12, anchor="middle", fill=GRIS)
        s.text(xr + wr / 2, y + 72, bits, size=11, anchor="middle", fill=GRIS)
        yr.append(y + 45)
    # gestion_anemometre
    s.rect(xf, yb, wf, hb, fill=BLEU, stroke=BLEU_FONCE, width=2, rx=8)
    s.text(xf + wf / 2, yb + 28, "u_anemometre : gestion_anemometre", size=13, anchor="middle", weight="bold", fill="#fff", family=MONO)
    sous = [("synchro", "2 bascules + fronts"), ("porte 1 s", "cpt_porte"), ("MAE", "etat1 … etat3"), ("comptage", "fronts → Hz")]
    for i, (n, d) in enumerate(sous):
        x = xf + 14 + (i % 2) * 140
        y = yb + 50 + (i // 2) * 120
        s.rect(x, y, 132, 100, fill="#fff", stroke=BLEU_FONCE, width=1.5, rx=4)
        s.text(x + 66, y + 40, n, size=16, anchor="middle", weight="bold", fill=BLEU_FONCE)
        s.text(x + 66, y + 64, d, size=12, anchor="middle", fill=GRIS)
    # liaisons
    for y in yr:
        fleche_double(s, xi + wi, y, xr + 14, y)
    s.line(xr + wr - 14, yr[0], xf, yr[0])
    s.text((xr + wr + xf) / 2 - 7, yr[0] - 8, "raz_n, continu,", size=11, anchor="middle", fill=BLEU_FONCE)
    s.text((xr + wr + xf) / 2 - 7, yr[0] + 18, "start_stop", size=11, anchor="middle", fill=BLEU_FONCE)
    s.line(xf, yr[1], xr + wr - 14, yr[1])
    s.text((xr + wr + xf) / 2 - 7, yr[1] - 8, "data_valid,", size=11, anchor="middle", fill=BLEU_FONCE)
    s.text((xr + wr + xf) / 2 - 7, yr[1] + 18, "data_anemometre", size=11, anchor="middle", fill=BLEU_FONCE)
    # entree vers gestion_anemometre
    xin = xf + 80
    s.path(f"M {BOX_X},{y_f} L {xin},{y_f} L {xin},{yb + hb}")
    s.text(BOX_X + BOX_W / 2 + 120, TOP + BOX_H - 16, "clk et reset_n sont reliés à tous les process synchrones ; raz_n = config(0)",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, ["Vitesse = nombre de fronts montants de in_freq_anemometre pendant 1 s = fréquence en Hz (0 à 250, saturée à 255).",
             "Mode continu (config = 3) : une mesure par seconde. Mode monocoup : config = 5 lance une mesure, config = 1 remet data_valid à 0.",
             "Conduit exporté « anemometre » : port anemometre_in_freq du système mon_sopc. Pas de sortie vers l'extérieur."])
    s.save(f"{OUT}/09_BE_anemometre/schemas/schema_avalon_anemometre.svg")


def ex9_gestion():
    """Schema du module gestion_anemometre, meme presentation que gestion_compas."""
    W, TOP = 1640, 150
    BOX_X, BOX_W, BOX_H = 440, 810, 480
    pied_l = ["Dans le SOPC : raz_n, continu et start_stop viennent du registre config (b0, b1, b2) ;",
              "data_valid et data_anemometre sont relus dans le registre code (b9 et b7..b0).",
              "in_freq_anemometre : anémomètre simulé par avalon_pwm_1 (liaison interne si SW1 = 1, fil JP1 broche 5 → 6 si SW1 = 0)."]
    H = TOP + BOX_H + 40 + 22 * len(pied_l) + 10
    s = Svg(W, H)
    titre(s, "BE : module gestion_anemometre (vitesse du vent)")
    entite(s, BOX_X, TOP, BOX_W, BOX_H, "gestion_anemometre", "src/gestion_anemometre.vhd")
    generique(s, BOX_X + 16, TOP + 28, "generic N_1S = 50 000 000 (porte de 1 s)")
    y_raz, y_clk, y_f, y_cont, y_ss = TOP + 60, TOP + 130, TOP + 225, TOP + 320, TOP + 405
    entree(s, y_raz, BOX_X, "raz_n", "config b0 · actif à 0")
    horloge(s, TOP - 5, y_clk, BOX_X, note="clk_0 · 50 MHz", nom="clk_50M")
    entree(s, y_f, BOX_X, "in_freq_anemometre", "0 à 250 Hz")
    entree(s, y_cont, BOX_X, "continu", "config b1 · 1 = continu")
    entree(s, y_ss, BOX_X, "start_stop", "config b2 · monocoup")
    x1, w1 = BOX_X + 40, 150      # synchro
    x2, w2 = BOX_X + 300, 200     # porte + MAE
    x3, w3 = BOX_X + 600, 170     # comptage + sortie
    s.bloc(x1, y_f - 45, w1, 90, [("Synchro", ""), ("2 bascules", ""), ("+ front montant", "")])
    s.bloc(x1, y_ss - 45, w1, 90, [("start_stop", ""), ("fronts ↑ et ↓", "")])
    y_t1, h_t1 = TOP + 50, 80
    s.bloc(x2, y_t1, w2, h_t1, [("Porte 1 s", ""), ("cpt_porte", "")])
    y_mae, h_mae = TOP + 190, 260
    s.bloc(x2, y_mae, w2, h_mae, [("MAE", ""), ("etat1 : attente", ""), ("etat2 : comptage", ""),
                                  ("etat3 : mémorisation", ""), ("", ""), ("ep / es, signal etat", "jaune")])
    y_mes, h_mes = TOP + 180, 100
    s.bloc(x3, y_mes, w3, h_mes, [("Comptage", ""), ("fronts montants", ""), ("nb_fronts ≤ 255", "")])
    y_so, h_so = TOP + 335, 115
    s.bloc(x3, y_so, w3, h_so, [("Sortie", ""), ("vitesse = nb_fronts", ""), ("valid = 1 en etat3", ""), ("= 0 si start_stop ↓", "")])
    s.line(BOX_X, y_f, x1, y_f)
    s.line(BOX_X, y_ss, x1, y_ss)
    s.line(BOX_X, y_cont, x2, y_cont)
    xm = (x1 + w1 + x2) / 2
    # front_montant vers le comptage (passe sous la MAE)
    yh, xh = y_mae - 22, x2 + w2 / 2          # passage au-dessus de la fleche fin_porte (saut)
    s.path(f"M {x1 + w1},{y_f} L {xm},{y_f} L {xm},{yh} L {xh - 9},{yh} A 9 9 0 0 1 {xh + 9},{yh} "
           f"L {x3 - 30},{yh} L {x3 - 30},{y_mes + 25} L {x3},{y_mes + 25}")
    s.text(xm + 10, yh - 8, "front_montant", size=12, weight="bold", fill=BLEU_FONCE)
    s.line(x1 + w1, y_ss, x2, y_ss)
    s.text(xm, y_ss - 9, "start_monte,", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm, y_ss + 19, "start_descend", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.line(x2 + w2 / 2, y_t1 + h_t1, x2 + w2 / 2, y_mae)
    s.text(x2 + w2 / 2 + 8, y_t1 + h_t1 + 22, "fin_porte", size=13, weight="bold", fill=BLEU_FONCE)
    xm2 = (x2 + w2 + x3) / 2
    y_a = y_mes + h_mes / 2 + 15
    s.line(x2 + w2, y_a, x3, y_a)
    s.text(xm2, y_a - 9, "etat2 :", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm2, y_a + 19, "compter", size=12, anchor="middle", fill=GRIS, style="italic")
    s.line(x3 + w3 / 2, y_mes + h_mes, x3 + w3 / 2, y_so)
    s.text(x3 + w3 / 2 + 8, (y_mes + h_mes + y_so) / 2 + 5, "nb_fronts", size=13, weight="bold", fill=BLEU_FONCE)
    y_b = y_so + h_so / 2
    s.line(x2 + w2, y_b, x3, y_b)
    s.text(xm2, y_b - 9, "etat3 :", size=12, anchor="middle", weight="bold", fill=BLEU_FONCE)
    s.text(xm2, y_b + 19, "mémoriser", size=12, anchor="middle", fill=GRIS, style="italic")
    y_dv, y_dc = y_so + 30, y_so + h_so - 30
    s.line(x3 + w3, y_dv, BOX_X + BOX_W, y_dv, arrow=False)
    sortie(s, y_dv, BOX_X + BOX_W, "data_valid", "code b9", None)
    s.line(x3 + w3, y_dc, BOX_X + BOX_W, y_dc, arrow=False)
    sortie(s, y_dc, BOX_X + BOX_W, "data_anemometre[7..0]", "code b7..b0 · fréquence en Hz", 8)
    s.text(BOX_X + BOX_W / 2, TOP + BOX_H - 14, "clk_50M et raz_n sont reliés à tous les process synchrones",
           size=13, anchor="middle", fill=GRIS, style="italic")
    pied(s, pied_l)
    s.save(f"{OUT}/09_BE_anemometre/schemas/schema_gestion_anemometre.svg")


def ex9_mae():
    W, H = 1300, 700
    s = Svg(W, H)
    titre(s, "BE : machine à états de gestion_anemometre")
    R = 72
    pos = {1: (260, 250), 2: (1040, 250), 3: (650, 520)}
    noms = {1: ("etat1", "attente"), 2: ("etat2", "comptage"), 3: ("etat3", "mémorisation")}
    sorties = {1: "cpt_porte = 0, nb_fronts = 0", 2: "porte de 1 s : nb_fronts + 1 à chaque front montant",
               3: "vitesse = nb_fronts, data_valid = 1 (1 cycle)"}
    for k, (x, y) in pos.items():
        s.add(f'<circle cx="{x}" cy="{y}" r="{R}" fill="{BLEU}" stroke="{BLEU_FONCE}" stroke-width="2.5"/>')
        s.text(x, y - 4, noms[k][0], size=20, anchor="middle", weight="bold", fill="#fff", family=MONO)
        s.text(x, y + 20, noms[k][1], size=14, anchor="middle", fill="#ffe08a")
        dy = -R - 14 if k in (1, 2) else R + 26
        s.text(x, y + dy, sorties[k], size=13, anchor="middle", fill=GRIS, style="italic")
    s.line(80, 250, 260 - R, 250)
    s.text(70, 240, "raz_n = 0", size=14, anchor="end", weight="bold")
    def cond(x, y, lignes, anchor="middle"):
        for i, l in enumerate(lignes):
            s.text(x, y + i * 19, l, size=14, anchor=anchor, fill=BLEU_FONCE, weight="bold" if i == 0 else "normal")
    # 1 -> 2
    s.line(260 + R, 235, 1040 - R, 235)
    cond(650, 192, ["continu = 1", "ou (continu = 0 et start_stop passe à 1)"])
    # 2 -> 1 (abandon)
    s.path(f"M {1040 - R + 8},{278} L {260 + R - 8},{278}")
    cond(650, 304, ["continu = 0 et start_stop = 0 (abandon)"])
    # 2 -> 3
    s.path(f"M {1040 - 40},{250 + R - 12} L {650 + 50},{520 - R + 18}")
    cond(905, 420, ["fin_porte = 1", "(cpt_porte = N_1S − 1)"], anchor="start")
    # 3 -> 2 (continu)
    s.path(f"M {650 + R},{520 + 10} Q {1120},{560} {1040 + 30},{250 + R - 8}")
    cond(1090, 515, ["continu = 1", "(porte suivante, sans trou)"], anchor="start")
    # 3 -> 1
    s.path(f"M {650 - 50},{520 - R + 18} L {260 + 40},{250 + R - 12}")
    cond(395, 420, ["continu = 0", "(monocoup : fin)"], anchor="end")
    pied(s, ["Sans condition vraie, la machine reste dans son état. data_valid est aussi remis à 0 quand start_stop passe à 0,",
             "et au départ d'une mesure monocoup. La vitesse (8 bits) est la fréquence en Hz, saturée à 255."])
    s.save(f"{OUT}/09_BE_anemometre/schemas/mae_gestion_anemometre.svg")


ex3()
ex5()
ex6()
ex7_composant()
ex7_sopc()
ex8_composant()
ex8_mae()
ex8_gestion()
ex9_composant()
ex9_gestion()
ex9_mae()
print("ok")
