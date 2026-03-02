# Flujo de Despliegue Automatizado (GitOps) - Documentación de Auditoría

Este documento describe paso a paso el ciclo de vida de un cambio de código, desde su desarrollo hasta su despliegue en el clúster usando la filosofía **GitOps**.

El proceso garantiza la trazabilidad, inmutabilidad de la infraestructura y separación de responsabilidades entre el código fuente de la aplicación y las configuraciones de despliegue.

---

## FASE 1: Integración Continua (CI) - Repositorio de Aplicación

### Paso 1: Aprobación y Fusión de Código
Un desarrollador introduce nuevas características o correcciones en el repositorio de la aplicación (`deploy-argo-app`). El código es revisado (Pull Request) y se fusiona (Merge) hacia la rama principal (`main`).

### Paso 2: Ejecución del Pipeline (GitHub Actions)
La fusión en `main` actúa como un disparador que inicia el flujo de trabajo (`.github/workflows/docker-publish.yml`). 
El sistema de CI provisiona un entorno temporal para empaquetar de forma determinista la aplicación en un entorno seguro.

### Paso 3: Construcción y Publicación del Artefacto
El pipeline compila el código fuente usando contenedores inmutables (Docker) y empaqueta la aplicación en una **Imagen Docker**.
La imagen es firmada o etiquetada con un identificador único (frecuentemente el hash del commit o una etiqueta `latest`) y subida al repositorio de artefactos autorizado (Docker Hub: `pablogonzalezr001/api-gateway` y `pablogonzalezr001/microservice-one`).

---

## FASE 2: Despliegue Continuo (CD) - El rol del repositorio GitOps

Aquí es donde entra en juego el repositorio externo: **`/workspace/antigravity/ci-cd/own/gitops-argo-deploy`**.

Por regla de auditoría y buenas prácticas, **un clúster de Kubernetes nunca extrae aplicaciones por su cuenta, ni los pipelines empujan cambios directamente al clúster**. En su lugar, el clúster *reacciona* a los cambios declarados en un repositorio específico de despliegue.

### Paso 4: Monitoreo del Registro de Imágenes (Argo CD Image Updater)
Dentro del clúster opera un componente de seguridad y monitoreo llamado **Argo CD Image Updater**.
Este componente consulta periódicamente a Docker Hub buscando nuevas versiones de las imágenes autorizadas. Al detectar que el pipeline (del Paso 3) ha subido una nueva imagen, inicia el proceso de actualización.

### Paso 5: Intervención del Repositorio `gitops-argo-deploy` (Origen de la Verdad)
El repositorio `gitops-argo-deploy` almacena estructuradamente archivos YAML formales (`api-gateway-deployment.yaml` y `microservice-one-deployment.yaml`) que declaran explícitamente **qué debe estar corriendo en el clúster**. Es la única "Fuente de la Verdad" (Source of Truth).

**Mecanismo de Actualización:** 
En lugar de modificar el clúster en vivo, cuando el *Image Updater* detecta una imagen nueva, **modifica automáticamente el repositorio `gitops-argo-deploy`** o genera un parámetro sobrescrito (utilizando la estrategia `write-back-method` configurada en la Application `argo-application.yaml`). 
Esto deja una pista de auditoría clara en Git: "La versión de la imagen cambió de X a Y".

### Paso 6: Detección y Sincronización (Argo CD)
**Argo CD** vigila permanentemente los archivos almacenados en el repositorio `gitops-argo-deploy`.
Cuando nota el cambio reflejado en el Paso 5, Argo CD identifica una "desviación" (Drift) entre la configuración almacenada en el repositorio (`gitops-argo-deploy`) y lo que está ejecutándose físicamente en el clúster de Kubernetes (Minikube).

### Paso 7: Despliegue Físico
Al detectar la desviación, Argo CD aplica la política de sincronización automática.
Se comunica con la API de Kubernetes para solicitar el reemplazo de los contenedores obsoletos por los nuevos contenedores declarados en los manifiestos, redirigiendo el tráfico sin interrupciones (Rolling Update).

---

## Resumen para Auditoría
1. **Separación de Privilegios:** El código fuente (repositorio de la app) y los destinos de despliegue (repositorio GitOps) están rígidamente separados.
2. **Inmutabilidad e Historial:** Todos los despliegues ejecutados en los clústeres pueden ser recreados o revertidos de manera instantánea simplemente revisando los commits del historial del repositorio `gitops-argo-deploy`.
3. **Ausencia de acceso manual:** Nadie requiere credenciales operativas directas al clúster de Kubernetes (`kubectl apply`) para introducir nuevas características. El clúster se gestiona a sí mismo extrayendo la información exclusivamente desde el repositorio GitOps autorizado.
