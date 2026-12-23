<div align="center">

# ⚡ QuizLive

### Application mobile de quiz multijoueur en temps réel

![Flutter](https://img.shields.io/badge/Flutter-4A1538?style=for-the-badge&logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-8E2F63?style=for-the-badge&logo=dart&logoColor=white) ![Firebase](https://img.shields.io/badge/Firebase-D6457F?style=for-the-badge&logo=firebase&logoColor=white)

[📱 Aperçu](#-aperçu) · [✨ Fonctionnalités](#-fonctionnalités) · [🏗️ Architecture](#️-architecture) · [🚀 Lancer](#-lancer-le-projet)

</div>

---

## 🎯 Le projet

Un présentateur anime un quiz, plusieurs joueurs le rejoignent avec un code et répondent depuis leur téléphone. Cloud Firestore synchronise les questions et les scores en direct.

**Points clés :** 📱 Flutter · ⚡ temps réel · 👥 multi-utilisateur · 🔐 deux rôles · 🏆 classement

## 📱 Aperçu

<table>
  <tr>
    <th>Connexion</th><th>Création du quiz</th><th>Question en direct</th><th>Classement</th>
  </tr>
  <tr>
    <td><img src="connexion.png" alt="Écran de connexion" width="220"></td>
    <td><img src="creation.png" alt="Création d’un quiz" width="220"></td>
    <td><img src="question.png" alt="Question en direct" width="220"></td>
    <td><img src="classement.png" alt="Classement des joueurs" width="220"></td>
  </tr>
</table>

## ✨ Fonctionnalités

| 🎤 Présentateur | 🙋 Participant |
|---|---|
| Créer, modifier et supprimer des quiz à choix multiples | Rejoindre une session avec un code à 6 chiffres, avant le début |
| Définir les points et la durée indiquée par question | Répondre aux questions en direct |
| Lancer une session avec code et QR code | Marquer des points à chaque bonne réponse |
| Passer d’une question à l’autre | Consulter ses résultats et le classement |

Les deux profils disposent d’une inscription et d’une connexion par e-mail.

## 🔄 Déroulement d’une partie

```mermaid
sequenceDiagram
    participant P as Présentateur
    participant F as Cloud Firestore
    participant J as Participant
    P->>F: Crée une session (code à 6 chiffres)
    J->>F: Rejoint avec le code
    P->>F: Affiche la question suivante
    F-->>J: Mise à jour en direct
    J->>F: Envoie la réponse et les points
    F-->>P: Réponses et scores à jour
```

## 🧩 Ce que ce projet démontre

- **Synchronisation en temps réel** : les écrans écoutent le document de session avec les flux Firestore (`snapshots()`).
- **Modélisation NoSQL** : la session regroupe le code, l’état de la partie, les questions, les participants et les réponses.
- **Mises à jour concurrentes** : les scores sont ajoutés avec `FieldValue.increment`.
- **Parcours par rôle** : le présentateur et le participant arrivent sur des écrans différents.

## 🗃️ Modèle de données

| Collection | Contenu principal |
|---|---|
| `users` | Nom, e-mail, rôle |
| `quizzes` | Titre et questions |
| `sessions` | Code, statut, question courante, participants, réponses |

## 🏗️ Architecture

| Élément | Choix |
|---|---|
| Application | Flutter (Dart) |
| Gestion d’état de l’authentification | Provider |
| Service d’authentification | Firebase Authentication, via `AuthService` |
| Données et temps réel | Cloud Firestore |

```text
lib/
├── models/     # Quiz et utilisateurs
├── screens/    # Authentification, présentateur, participant
├── services/   # Authentification
├── constants/  # Couleurs et textes
├── utils/      # Validation et fonctions utilitaires
├── theme/      # Thèmes clair et sombre
└── widgets/    # Composants réutilisables
```

## 🚀 Lancer le projet

Prérequis : Flutter et un projet Firebase avec l’authentification e-mail et Firestore activés.

```bash
git clone https://github.com/farahghazouani/quiz_app.git
cd quiz_app
flutter pub get
flutterfire configure
flutter run
```

## 🛣️ Limites actuelles et prochaines étapes

- Compte à rebours actif avec verrouillage des réponses
- Règles de sécurité Firestore et calcul des scores côté serveur
- Tests automatisés

---

<div align="center">

**Farah Ghazouani** · [GitHub](https://github.com/farahghazouani) · [LinkedIn](https://www.linkedin.com/in/farah-ghazouani/)

</div>
