import { describe, expect, it, vi } from 'vitest'
import { BistroApiError } from './api-client'
import { crearSesionBistro } from './token-session'

const rechazo = () => new BistroApiError('Bistrosoft API 401: HTTP 401 Unauthorized', 401)

describe('crearSesionBistro', () => {
  it('pide el token una sola vez y lo reusa en todas las páginas', async () => {
    const obtener = vi.fn(async () => 'cacheado')
    const conToken = crearSesionBistro(obtener)
    const llamar = vi.fn(async (t: string) => t)

    await conToken(llamar)
    await conToken(llamar)

    expect(obtener).toHaveBeenCalledTimes(1)
    expect(obtener).toHaveBeenCalledWith(false)
    expect(llamar).toHaveBeenNthCalledWith(2, 'cacheado')
  })

  it('si Bistrosoft rechaza el token cacheado, pide uno nuevo y reintenta', async () => {
    const obtener = vi.fn(async (forzar: boolean) => (forzar ? 'nuevo' : 'muerto'))
    const conToken = crearSesionBistro(obtener)
    const llamar = vi.fn(async (t: string) => {
      if (t === 'muerto') throw rechazo()
      return 'ventas'
    })

    await expect(conToken(llamar)).resolves.toBe('ventas')
    expect(obtener).toHaveBeenLastCalledWith(true)

    // Las páginas siguientes usan el token nuevo, sin volver a pedirlo.
    await conToken(llamar)
    expect(obtener).toHaveBeenCalledTimes(2)
    expect(llamar).toHaveBeenLastCalledWith('nuevo')
  })

  it('renueva una sola vez: si el token nuevo también da 401, corta con ese error', async () => {
    const obtener = vi.fn(async () => 'x')
    const conToken = crearSesionBistro(obtener)
    const llamar = vi.fn(async () => {
      throw rechazo()
    })

    await expect(conToken(llamar)).rejects.toMatchObject({ status: 401 })
    expect(obtener).toHaveBeenCalledTimes(2)
    expect(llamar).toHaveBeenCalledTimes(2)

    await expect(conToken(llamar)).rejects.toMatchObject({ status: 401 })
    expect(obtener).toHaveBeenCalledTimes(2)
  })

  it('otros errores no renuevan el token', async () => {
    const obtener = vi.fn(async () => 'ok')
    const conToken = crearSesionBistro(obtener)
    const llamar = vi.fn(async () => {
      throw new BistroApiError('Bistrosoft API 429', 429)
    })

    await expect(conToken(llamar)).rejects.toMatchObject({ status: 429 })
    expect(obtener).toHaveBeenCalledTimes(1)
  })
})
