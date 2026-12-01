import QtQuick
import QtTest
import "../../basti-shell/modules/fond"

// Souris et clavier de la grille du bureau : qmltestrunner-qt6 -input tools/tests
Item {
    width: 500
    height: 400

    GrilleIcones {
        id: grille
        width: 500
        height: 400
        celluleL: 100
        celluleH: 100
        tuile: Item {}
        onDeplacement: p => positions = p
        onOuvrir: liste => ouverts = liste.map(e => e.fichier)
        onDepotSur: (cible, liste) => depots.push([cible.fichier].concat(liste.map(e => e.fichier)))
    }

    property var ouverts: []
    property var depots: []

    TestCase {
        name: "Grille"
        when: windowShown

        function init() {
            grille.celluleL = 100;
            grille.celluleH = 100;
            grille.elements = ["a", "b", "c", "d", "e"].map((n, i) => ({ chemin: "/" + n, fichier: n, groupe: i < 3 ? 0 : 1 }));
            grille.positions = ({});
            grille.selection = [];
            grille.parGroupe = false;
            ouverts = [];
            depots = [];
        }
        // centre de la case (colonne, ligne)
        function p(c) { return c * 100 + 50; }
        function cliquer(c, l, modificateurs) { mouseClick(grille, p(c), p(l), Qt.LeftButton, modificateurs ?? Qt.NoModifier, 600); }
        function glisser(x1, y1, x2, y2) {
            mousePress(grille, x1, y1);
            mouseMove(grille, (x1 + x2) / 2, (y1 + y2) / 2, -1, Qt.LeftButton);
            mouseMove(grille, x2, y2, -1, Qt.LeftButton);
            mouseRelease(grille, x2, y2);
            wait(600);
        }

        function test_placement_en_colonnes() {
            compare(grille.cases.a, [0, 0]);
            compare(grille.cases.e, [1, 0]);
        }
        function test_nouvelle_colonne_par_groupe() {
            grille.parGroupe = true;
            compare(grille.cases.d, [1, 0]);
        }
        function test_position_memorisee_hors_ecran_bornee_et_sans_doublon() {
            grille.positions = ({ a: [50, 50], b: [4, 3] });
            compare(grille.cases.a, [4, 3]);
            verify(String(grille.cases.b) !== "4,3");
            compare(grille.cases.c, [0, 0]);
        }
        function test_clic_ctrl_maj() {
            cliquer(0, 0);
            compare(grille.selection, ["/a"]);
            cliquer(0, 2, Qt.ControlModifier);
            compare(grille.selection, ["/a", "/c"]);
            cliquer(0, 0, Qt.ControlModifier);
            compare(grille.selection, ["/c"]);
            cliquer(1, 0, Qt.ShiftModifier);
            compare(grille.selection, ["/a", "/b", "/c", "/d", "/e"]);
            cliquer(3, 3);
            compare(grille.selection, []);
        }
        function test_clic_sur_selection_multiple_la_reduit() {
            grille.selection = ["/a", "/b"];
            cliquer(0, 1);
            compare(grille.selection, ["/b"]);
        }
        function test_rectangle() {
            glisser(300, 250, 50, 150);
            compare(grille.selection.slice().sort(), ["/b", "/c"]);   // e est en haut de la colonne 1, hors cadre
        }
        function test_deplacer_une_icone() {
            glisser(p(0), p(0), p(3) + 20, p(2) - 15);
            compare(grille.cases.a, [3, 2]);
            compare(grille.cases.b, [0, 1]);
        }
        function test_deplacer_un_groupe() {
            grille.selection = ["/a", "/b"];
            glisser(p(0), p(0), p(2), p(0));
            compare(grille.cases.a, [2, 0]);
            compare(grille.cases.b, [2, 1]);
        }
        function test_depot_sur_case_occupee() {
            glisser(p(0), p(0), p(0), p(1));
            compare(grille.cases.b, [0, 1]);
            verify(String(grille.cases.a) !== "0,1");
            verify(grille.positions.a !== undefined);   // le dépôt a bien eu lieu
        }
        function dossier(nom) {
            grille.elements = grille.elements.map(e => e.fichier === nom ? Object.assign({}, e, { estDossier: true }) : e);
        }
        function test_depot_au_centre_d_un_dossier() {
            dossier("c");
            grille.selection = ["/a", "/b"];
            glisser(p(0), p(0), p(0), p(2));
            compare(depots, [["c", "a", "b"]]);
            compare(grille.positions, ({}));
        }
        function test_depot_au_bord_d_un_dossier_ne_fait_que_ranger() {
            dossier("c");
            glisser(p(0), p(0), p(0), p(2) - 42);
            compare(depots, []);
            verify(grille.positions.a !== undefined);
        }
        function test_depot_sur_un_fichier_ne_transfere_rien() {
            glisser(p(0), p(0), p(0), p(2));
            compare(depots, []);
        }
        function test_petit_mouvement_reste_un_clic() {
            glisser(p(0), p(0), p(0) + 3, p(0) + 3);
            compare(grille.cases.a, [0, 0]);
            compare(grille.selection, ["/a"]);
        }
        function test_double_clic() {
            mouseDoubleClickSequence(grille, p(0), p(1));
            compare(ouverts, ["b"]);
        }
        function apercus() {
            return Array.from(grille.children).filter(i => i.objectName === "apercu")
                .map(i => [Math.floor(i.x / grille.pasL), Math.floor(i.y / grille.pasH)]);
        }
        // 500x400 avec des cases d'au moins 90x90 : 5 colonnes de 100, 4 lignes de 100
        function test_derniere_case_au_bord() {
            grille.celluleL = 90;
            grille.celluleH = 90;
            grille.positions = ({ a: [4, 3] });
            const z = grille.zone(grille.elements[0]);
            compare(z.x + z.width + 4, grille.width);
            compare(z.y + z.height + 4, grille.height);
            mouseClick(grille, 495, 395);
            compare(grille.selection, ["/a"]);
        }
        function test_apercu_egal_au_depot() {
            grille.celluleL = 90;
            grille.celluleH = 90;
            grille.selection = ["/a", "/b"];
            mousePress(grille, p(0), p(0));
            mouseMove(grille, 200, 100, -1, Qt.LeftButton);
            mouseMove(grille, 495, 395, -1, Qt.LeftButton);
            wait(50);
            const annonce = apercus();
            compare(annonce.length, 2);
            mouseRelease(grille, 495, 395);
            compare([grille.cases.a, grille.cases.b], annonce);
            compare(grille.cases.a, [4, 3]);
            compare(apercus(), []);
        }
        function test_pas_d_apercu_au_dessus_d_un_dossier() {
            dossier("c");
            mousePress(grille, p(0), p(0));
            mouseMove(grille, p(0), p(1), -1, Qt.LeftButton);
            mouseMove(grille, p(0), p(2), -1, Qt.LeftButton);
            wait(50);
            compare(apercus(), []);
            mouseRelease(grille, p(0), p(2));
        }
        function test_clavier() {
            cliquer(0, 0);
            keyClick(Qt.Key_Down);
            compare(grille.selection, ["/b"]);
            keyClick(Qt.Key_Right);
            compare(grille.selection, ["/e"]);
            keyClick(Qt.Key_A, Qt.ControlModifier);
            compare(grille.selection.length, 5);
            keyClick(Qt.Key_Escape);
            compare(grille.selection, []);
        }
    }
}
