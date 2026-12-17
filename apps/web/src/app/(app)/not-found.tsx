import { EmptyState } from "@/components/ui/empty-state";
import { ButtonLink } from "@/components/ui/button";
export default function NotFound() {
  return <EmptyState icon="🥊" title="Esta página no existe" action={<ButtonLink href="/">Volver al inicio</ButtonLink>}>Puede que el enlace esté mal escrito o que la página se haya movido.</EmptyState>;
}
