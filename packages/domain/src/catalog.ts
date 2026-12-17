export const DISCIPLINES = {
  boxeo: { label: "Boxeo", icon: "🥊" },
  kickboxing: { label: "Kickboxing", icon: "🦵" },
  mma: { label: "MMA", icon: "🤼" },
  muay_thai: { label: "Muay Thai", icon: "🇹🇭" },
} as const;
export type Discipline = keyof typeof DISCIPLINES;

export const LEVELS = { amateur: "Amateur", profesional: "Profesional" } as const;
export type Level = keyof typeof LEVELS;

export const ROLES = {
  peleador: "Peleador",
  entrenador: "Entrenador",
  admin_gimnasio: "Administrador de gimnasio",
  organizador: "Organizador de eventos",
  oficial: "Oficial de evento",
  moderador: "Moderador",
} as const;
export type Role = keyof typeof ROLES;

/** Roles que el propio usuario puede activar desde su perfil (moderador y oficial se asignan). */
export const SELF_ASSIGNABLE_ROLES: Role[] = ["peleador", "entrenador", "admin_gimnasio", "organizador"];

export const RESULT_METHODS = {
  ko: "KO",
  tko: "TKO",
  decision_unanime: "Decisión unánime",
  decision_dividida: "Decisión dividida",
  decision_mayoritaria: "Decisión mayoritaria",
  sumision: "Sumisión",
  descalificacion: "Descalificación",
  abandono: "Abandono / retiro de esquina",
  detencion_medica: "Detención médica",
} as const;
export type ResultMethod = keyof typeof RESULT_METHODS;

export const VERIFICATION_LEVELS = {
  sin_verificar: { label: "Sin verificar", badge: "⚪" },
  identidad: { label: "Identidad verificada", badge: "🔵" },
} as const;
