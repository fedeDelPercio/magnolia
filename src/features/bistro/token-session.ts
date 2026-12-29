import { BistroApiError } from './api-client'

/**
 * Guarda el token de Bistrosoft durante una sincronización y lo renueva una
 * vez si la API lo rechaza.
 *
 * Bistrosoft a veces invalida el token antes del vencimiento que nos informó
 * (pasó el 28/12/2026: dos corridas seguidas con 401 y el token cacheado
 * "vigente" hasta el día siguiente). Sin esto, la sync reusaba el token muerto
 * hasta que vencía y ese día quedaba sin ventas.
 *
 * `obtener(true)` tiene que pedir un token nuevo sí o sí (sin mirar el cache).
 */
export function crearSesionBistro(obtener: (forzarNuevo: boolean) => Promise<string>) {
  let token: string | null = null
  let renovado = false

  return async function conToken<T>(llamar: (token: string) => Promise<T>): Promise<T> {
    token ??= await obtener(false)
    try {
      return await llamar(token)
    } catch (e) {
      const rechazado = e instanceof BistroApiError && e.status === 401
      if (!rechazado || renovado) throw e
      renovado = true
      token = await obtener(true)
      return await llamar(token)
    }
  }
}
