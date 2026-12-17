export type LegacyCounts = {
  categories: number
  subjects: number
  topics: number
  sessions: number
  questions: number
  lessons: number
  exams: number
  essays: number
  settings: number
}

export type MigrationPreview = {
  version: string
  counts: LegacyCounts
  warnings: string[]
}

const MAX_IMPORT_BYTES = 25 * 1024 * 1024

export function previewLegacyJson(rawJson: string): MigrationPreview {
  if (new TextEncoder().encode(rawJson).byteLength > MAX_IMPORT_BYTES) {
    throw new Error('O arquivo de importação excede o limite de 25 MB.')
  }

  const source: Record<string, unknown> = JSON.parse(rawJson)
  const count = (key: string): number => Array.isArray(source[key]) ? source[key].length : 0
  const settings = source.settings && typeof source.settings === 'object' ? 1 : 0

  return {
    version: typeof source.version === 'string' ? source.version : 'legado-desconhecido',
    counts: {
      categories: count('categories'), subjects: count('subjects'), topics: count('topics'),
      sessions: count('sessions'), questions: count('questions'), lessons: count('lessons'),
      exams: count('exams'), essays: count('essays'), settings,
    },
    warnings: source.version ? [] : ['A versão do arquivo não foi identificada; revise a prévia antes de confirmar.'],
  }
}
