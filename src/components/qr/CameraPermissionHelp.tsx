import { useState } from 'react';
import { ChevronDown, ChevronUp, ExternalLink, Info } from 'lucide-react';

const isSecure =
  typeof window !== 'undefined' &&
  (window.location.protocol === 'https:' || ['localhost', '127.0.0.1'].includes(window.location.hostname));

const origin = typeof window !== 'undefined' ? window.location.origin : '';

export function CameraPermissionHelp() {
  const [expanded, setExpanded] = useState(false);

  return (
    <div className="mt-3 rounded-lg border border-border bg-card px-4 py-3 text-foreground">
      <div className="flex items-start gap-2">
        <Info className="mt-0.5 h-4 w-4 shrink-0 text-accent" />
        <div className="min-w-0 flex-1">
          <button
            type="button"
            onClick={() => setExpanded((v) => !v)}
            className="flex w-full items-center justify-between gap-2 text-left"
          >
            <span className="text-sm font-semibold">¿No aparece el aviso para permitir la cámara?</span>
            {expanded ? (
              <ChevronUp className="h-4 w-4 shrink-0 text-muted-foreground" />
            ) : (
              <ChevronDown className="h-4 w-4 shrink-0 text-muted-foreground" />
            )}
          </button>

          {expanded && (
            <div className="mt-2 space-y-2 text-xs leading-relaxed text-muted-foreground">
              <p>
                Si el navegador no muestra el botón de permiso, o la app corre en un servidor sin HTTPS
                (sin candado verde), sigue estos pasos:
              </p>

              <div>
                <p className="font-semibold text-foreground">Google Chrome (computadora y Android)</p>
                <ol className="mt-1 list-decimal space-y-1 pl-5">
                  <li>
                    Abre una pestaña nueva y navega a{' '}
                    <code className="rounded bg-muted px-1.5 py-0.5 font-mono text-[11px] text-foreground">
                      chrome://flags/#unsafely-treat-insecure-origin-as-secure
                    </code>
                  </li>
                  <li>
                    En el campo de texto, escribe la dirección de esta aplicación:{' '}
                    <code className="rounded bg-muted px-1.5 py-0.5 font-mono text-[11px] break-all text-foreground">
                      {origin || 'http://DIRECCION-DEL-SERVIDOR'}
                    </code>
                    <button
                      type="button"
                      onClick={() => void navigator.clipboard?.writeText(origin).catch(() => {})}
                      className="ml-2 inline-flex items-center gap-1 rounded border border-border px-1.5 py-0.5 text-[11px] font-medium text-foreground transition hover:bg-muted"
                      disabled={!origin}
                    >
                      <ExternalLink className="h-3 w-3" />
                      Copiar
                    </button>
                  </li>
                  <li>Selecciona la opción <span className="font-semibold text-foreground">Enabled</span> en el menú derecho.</li>
                  <li>Pulsa el botón <span className="font-semibold text-foreground">Relaunch</span> que aparece abajo para reiniciar Chrome.</li>
                  <li>Vuelve a abrir la aplicación y acepta el permiso de cámara cuando aparezca.</li>
                </ol>
              </div>

              <div>
                <p className="font-semibold text-foreground">Otros navegadores</p>
                <p className="mt-1">
                  En Firefox y Safari la cámara solo funciona en sitios HTTPS o en{' '}
                  <code className="rounded bg-muted px-1.5 py-0.5 font-mono text-[11px]">localhost</code>; usa Chrome
                  con el paso anterior, o instala un certificado SSL en el servidor.
                </p>
              </div>

              {isSecure && (
                <p className="rounded-md bg-success/10 px-2 py-1.5 text-success">
                  Esta página se está cargando de forma segura (HTTPS o localhost), por lo que el navegador debería
                  mostrar el permiso de cámara normalmente.
                </p>
              )}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
