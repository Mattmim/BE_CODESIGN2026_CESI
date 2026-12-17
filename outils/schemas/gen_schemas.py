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


def horloge(s, y_cercle, y, x_box, note="FPGA_CLK1_50 · 50 MHz"):
    r = 30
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


ex3()
ex5()
ex6()
print("ok")
