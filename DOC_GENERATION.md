## Régénération des documents à l'étape « À signer »

Lors du passage d'une convention au statut `4. A signer` (`ConventionStatut.A_SIGNER`), la tâche Celery `task_generate_and_send` (`conventions/tasks.py`) génère le PDF sur le stockage (`conventions/<uuid>/convention_docs/<uuid>.pdf`), sauvegarde `donnees_validees` et envoie l'email de validation au bailleur.

Selon le besoin, il est possible de régénérer les documents manuellement en suivant les procédures ci-dessous.

### 1. Via un shell Django (forcer la régénération et écraser un PDF existant)

Si un PDF existe déjà sur le stockage (par exemple après une correction de données en base) et doit être remplacé, ouvrir un shell Django (`python manage.py shell`, ou via `scalingo --region osc-fr1 -app <nom-app> run python manage.py shell`) :

- **Régénérer uniquement le PDF sans renvoyer d'email** (prend en compte `fichier_override_cerfa`, met à jour `donnees_validees` et écrase `conventions/<uuid>/convention_docs/<uuid>.pdf` sur le stockage ) :

```python
from conventions.tasks import task_generate_pdf
task_generate_pdf.delay("<convention_uuid>")
```
