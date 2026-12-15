<h1 align="center">AzureGuard</h1>

<p align="center"><strong>Español</strong> | <a href="README.en.md">English</a></p>

<p align="center"><strong>Microsoft Azure · Laboratorio de infraestructura cloud y seguridad de identidades</strong></p>

<p align="center">
  <img src="https://img.shields.io/badge/Microsoft_Azure-0078D4?style=flat-square&logo=microsoftazure&logoColor=white" alt="Microsoft Azure">
  <img src="https://img.shields.io/badge/Microsoft_Entra_ID-0078D4?style=flat-square" alt="Microsoft Entra ID">
  <img src="https://img.shields.io/badge/Windows_Server-2022-0078D4?style=flat-square" alt="Windows Server 2022">
  <img src="https://img.shields.io/badge/IaC-Bicep-5C2D91?style=flat-square" alt="Bicep">
  <img src="https://img.shields.io/badge/Region-Spain_Central-0078D4?style=flat-square" alt="Spain Central">
</p>

<p align="center">
  <a href="#arquitectura">Arquitectura</a> ·
  <a href="#implementación">Implementación</a> ·
  <a href="#validación-de-seguridad">Validación de seguridad</a> ·
  <a href="#infraestructura-como-código">IaC</a> ·
  <a href="#documentación">Documentación</a>
</p>

## Descripción general

AzureGuard es un laboratorio práctico de administración y seguridad en Microsoft Azure que simula el entorno informático de una pequeña empresa. He desplegado la infraestructura desde el portal de Azure, configurado controles de identidad y red, y comprobado las restricciones de acceso con cuentas independientes y Azure Network Watcher.

El proyecto se centra en el **mínimo privilegio, la segmentación de red, la infraestructura privada, la auditoría y el control de costes**. Incluye una plantilla Bicep refactorizada para facilitar la reproducción de la infraestructura principal.

| Entorno | Configuración |
| --- | --- |
| Región | Spain Central (`spaincentral`) |
| Grupo de recursos | `rg-azureguard` |
| Máquina virtual | Windows Server 2022 Datacenter Gen2 · Standard D2s v5 · 2 vCPU / 8 GiB |
| Red virtual | `10.10.0.0/16` |
| IP pública del servidor | Ninguna |
| Identidad | 3 cuentas de prueba, 3 grupos de seguridad y RBAC a nivel de grupo de recursos |
| Validación | 7 comprobaciones manuales de red y acceso |
| Automatización | Bicep, Azure CLI y PowerShell |

## Arquitectura

```mermaid
flowchart TD
    subgraph IAM["Identidad y acceso — Microsoft Entra ID"]
        A["Administradores IT / Contributor"]
        S["Soporte IT / Reader"]
        E["Empleados / sin rol en el laboratorio"]
    end
    subgraph RG["rg-azureguard — Spain Central"]
        P["Azure Policy / NIC sin IP pública"]
        subgraph VNET["vnet-azureguard · 10.10.0.0/16"]
            M["Subred de administración · 10.10.1.0/24"]
            MN["nsg-management"]
            N["Subred de servidores · 10.10.2.0/24"]
            SN["nsg-servers"]
            VM["Windows Server 2022 · 10.10.2.4 · sin IP pública"]
            D["Subred default sin utilizar · 10.10.0.0/24"]
            M --- MN
            N --- SN
            SN --- VM
            M -. "RDP 3389 permitido por regla" .-> SN
        end
        MON["Azure Monitor"]
        LOG["Registro de actividad"]
        VM --> MON
    end
    A -->|"Gestionar recursos"| RG
    S -->|"Solo lectura"| RG
    E -. "Sin acceso asignado" .-> RG
    P -. "Restricción de configuración de NIC" .-> VM
```

La subred de administración está reservada para tareas administrativas; no contiene una VM cliente. La subred predeterminada se conserva de la exportación, está sin utilizar y no tiene NSG.

## Implementación

| Área | Controles implementados |
| --- | --- |
| Identidad y ciclo de vida | Usuarios y grupos de Entra ID, inicio de sesión con MFA y baja de empleados |
| Autorización | Contributor y Reader con ámbito de grupo de recursos |
| Redes | VNet segmentada, subredes privadas, NSG por subred y denegación explícita de entrada |
| Infraestructura | Windows Server privado, Trusted Launch, Secure Boot, vTPM e identidad administrada asignada por el sistema |
| Monitorización | Métricas de plataforma, Azure Activity Log y registros de inicio de sesión de Entra |
| Gobernanza | Directiva integrada que restringe IP públicas en interfaces de red |
| FinOps | Presupuesto mensual de 10 USD a nivel de suscripción con umbrales de coste real y previsto |
| Infraestructura como código | Plantilla Bicep compilada localmente; despliegue real no probado |

### Windows Server privado

El servidor no dispone de IP pública. Su interfaz está conectada a la subred de servidores y sujeta a las restricciones de su NSG.

<p align="center">
  <img src="screenshots/10-virtual-machine-overview.png" width="820" alt="VM Windows Server con IP privada y sin IP pública">
  <br><em>Configuración y detalles de red de la máquina virtual en Azure.</em>
</p>

### Segmentación de red

| NSG | Prioridad | Origen | Puerto de destino | Acción |
| --- | ---: | --- | --- | --- |
| nsg-management | 100 | Cualquiera | Cualquiera | Denegar |
| nsg-servers | 100 | Subred de administración | TCP 3389 | Permitir |
| nsg-servers | 200 | Cualquiera | Cualquiera | Denegar |

<p align="center">
  <img src="screenshots/08-nsg-servers-rules.png" width="950" alt="Reglas NSG de servidores">
  <br><em>Reglas personalizadas de tráfico entrante del NSG de servidores.</em>
</p>

### Identidad y control de acceso

| Grupo de seguridad | Identidad de prueba | Rol Azure RBAC | Ámbito |
| --- | --- | --- | --- |
| SG-IT-Admins | admin-lab | Contributor (Colaborador) | Grupo de recursos |
| SG-IT-Support | soporte-lab | Reader (Lector) | Grupo de recursos |
| SG-Employees | empleado-lab | Sin rol en el laboratorio | Ninguno |

Los permisos se asignan a grupos, no directamente a usuarios. Contributor puede administrar recursos, pero no conceder roles de Azure RBAC.

## Validación de seguridad

### 1. Network Watcher — IP flow verify

| Prueba | Origen | Destino | Resultado |
| --- | --- | --- | --- |
| RDP desde administración | 10.10.1.10 | TCP 3389 | Permitido |
| RDP externo (simulado) | 203.0.113.10 | TCP 3389 | Denegado |
| SMB desde administración | 10.10.1.10 | TCP 445 | Denegado |

<table>
  <tr><th width="50%">RDP autorizado</th><th width="50%">RDP no autorizado</th></tr>
  <tr>
    <td><img src="screenshots/13-ip-flow-allowed.png" alt="Acceso permitido por Allow-RDP-Management"></td>
    <td><img src="screenshots/14-ip-flow-denied.png" alt="Acceso denegado por Deny-All-Inbound"></td>
  </tr>
</table>

[Ver evidencia de denegación de SMB](screenshots/15-ip-flow-smb-denied.png).

IP flow verify evalúa reglas de seguridad, no conectividad real ni el firewall de Windows. La IP externa está reservada para documentación y el origen de administración es simulado.

### 2. RBAC — Pruebas interactivas de autorización

| Prueba | Esperado | Observado |
| --- | --- | --- |
| Reader consulta los recursos | Permitir | Correcto |
| Reader modifica etiquetas | Denegar | Correcto |
| Contributor modifica etiquetas | Permitir | Correcto |
| Empleado accede a recursos del laboratorio | Denegar | Correcto |

<table>
  <tr><th width="50%">Reader — modificación fallida</th><th width="50%">Contributor — modificación correcta</th></tr>
  <tr>
    <td align="center"><img src="screenshots/16-rbac-reader-allowed.png" alt="Error al asignar etiqueta con Reader"></td>
    <td align="center"><img src="screenshots/17-rbac-contributor-allowed.png" alt="Etiqueta asignada con Contributor"></td>
  </tr>
</table>

La captura de Reader muestra la operación fallida, pese al nombre original del archivo; no se capturó el código detallado del error. La consulta de recursos con Reader se comprobó durante el laboratorio. [Ver restricción de acceso del empleado](screenshots/18-rbac-employee-denied.png).

### 3. Gobernanza y control de costes

Se ha asignado al grupo de recursos una directiva integrada que restringe las IP públicas en las interfaces de red. La asignación es visible en el portal; no se ha probado un despliegue denegado por la directiva.

<p align="center">
  <img src="screenshots/21-azure-policy.png" width="850" alt="Asignación de Azure Policy">
  <br><em>Directiva de Azure Policy con ámbito de grupo de recursos.</em>
</p>

Se ha configurado un presupuesto mensual de **10 USD** a nivel de suscripción, con umbrales de coste real del 50 %, 80 % y 100 %, y de coste previsto del 100 %. [Ver presupuesto](screenshots/23-cost-management-budget.png).

La monitorización incluye [métricas de plataforma de la VM](screenshots/11-azure-monitor-metrics.png), el registro de actividad y los registros de autenticación de Entra.

## Infraestructura como código

La infraestructura principal se describe mediante una plantilla Bicep refactorizada, con parámetros de ejemplo y entrada segura de contraseña.

```powershell
az bicep build --file infrastructure/main.bicep
```

<p align="center">
  <img src="screenshots/22-bicep-infrastructure.png" width="600" alt="Compilación local de Bicep sin errores">
  <br><em>Compilación local de Bicep completada correctamente.</em>
</p>

La compilación no crea recursos. La plantilla incluye la red y la VM, pero no reproduce objetos de Entra, asignaciones RBAC, directivas, presupuestos ni toda la monitorización. No se ha validado un despliegue real mediante IaC. Los scripts de inventario son de solo lectura y no se han probado contra la suscripción real.

## Documentación

| Guía | Descripción |
| --- | --- |
| [Despliegue](docs/deployment.md) | Configuración y despliegue manual |
| [Gestión de identidades](docs/identity.md) | Entra ID, RBAC, MFA y baja de empleados |
| [Pruebas de seguridad](docs/security-testing.md) | Reglas NSG y validación manual |
| [Operaciones y FinOps](docs/operations.md) | Monitorización, gobernanza, presupuesto y limpieza |
| [Guía de Bicep](infrastructure/README.md) | Alcance y compilación local |
| [Galería de evidencias](screenshots/) | Capturas del portal y resultados de pruebas |

Las guías técnicas enlazadas se mantienen en inglés.

```text
AzureGuard/
├── docs/             # Documentación técnica
├── infrastructure/   # Bicep y parámetros de ejemplo
├── scripts/          # Inventario con Azure CLI y PowerShell
├── screenshots/      # Evidencias de implementación y validación
├── README.md         # Versión en castellano
└── README.en.md      # Versión en inglés
```

## Limitaciones y trabajo futuro

- Sin IP pública, Bastion, NAT Gateway ni sesiones RDP reales; no hay VM cliente en la subred de administración.
- Las subredes privadas no disponen de salida explícita a Internet, lo que puede limitar actualizaciones y gestión del sistema invitado.
- La subred predeterminada sin utilizar no tiene NSG; debe mantenerse vacía o protegerse antes de utilizarla.
- Queda pendiente comprobar la aplicación de la directiva mediante un despliegue denegado, la conectividad de extremo a extremo y el despliegue real con Bicep.
- Futuras ampliaciones: integración híbrida AD/Entra, Intune, automatización de gobernanza y pruebas.

## Consideraciones de costes y seguridad

Laboratorio personal, no infraestructura de producción. Mantener activo el límite de gasto de la prueba gratuita, desasignar la VM cuando no se utilice y eliminar recursos innecesarios al finalizar. Los presupuestos notifican, pero no detienen recursos. Nunca publicar credenciales, exportaciones originales, correos personales, IP públicas ni capturas sin anonimizar.

---

<p align="center"><strong>AzureGuard</strong> · Administración cloud, seguridad de identidades e infraestructura como código</p>
