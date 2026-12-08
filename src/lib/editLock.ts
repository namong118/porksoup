// 관리자 잠금 해제 토큰을 기기에 저장한다.
// 토큰은 서버(get_edit_lock_state / verify_edit_password RPC)가 만든 값이며 비밀번호나 해시가 아니다.
// 비밀번호가 바뀌면 서버의 토큰도 바뀌어, 저장된 토큰은 더 이상 통하지 않는다.

function storageKey(memberId: string): string {
  return `porksoup_edit_token:${memberId}`
}

function legacyKey(memberId: string): string {
  return `porksoup_edit_unlock:${memberId}`
}

export function getStoredUnlockToken(memberId: string): string | null {
  return localStorage.getItem(storageKey(memberId))
}

export function setStoredUnlockToken(memberId: string, token: string): void {
  localStorage.setItem(storageKey(memberId), token)
  localStorage.removeItem(legacyKey(memberId))
}

export function clearStoredUnlockToken(memberId: string): void {
  localStorage.removeItem(storageKey(memberId))
  localStorage.removeItem(legacyKey(memberId))
}
