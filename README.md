# porksoup

로스트아크 길드원의 주간 레이드 일정을 모아 파티를 편성하는 웹 사이트. https://porksoup.vercel.app

- React + TypeScript + Vite, Supabase(DB · Realtime · Storage), Vercel(서버리스 API · Cron)
- 매주 화요일 Cron 이 다음 주 일정 미제출자를 Discord 로 알린다 (`api/weekly-reminder.js`)

## 로컬 실행

`.env.example` 을 `.env` 로 복사해 값을 채운 뒤 `npm install` → `npm run dev`.
`.env` 는 커밋하지 않는다. 배포 값은 Vercel 환경 변수로 관리한다.

## 보안 구조와 한계

- 소규모 길드용이라 **로그인이 없다.** 닉네임을 고르면 사이트를 쓸 수 있고, 레이드·일정 테이블은
  RLS 정책상 anon 키로 읽고 쓸 수 있다. anon 키는 원래 브라우저 번들에 포함되는 공개 키다.
- 일정 관리 탭의 **관리자 잠금은 화면에서의 실수 방지용**이다. 비밀번호 해시는 `member_secrets`
  테이블에 bcrypt 로 두고 anon 은 접근할 수 없으며, 확인·설정은 security definer 함수
  (`verify_edit_password`, `set_edit_password`, `get_edit_lock_state`)로만 한다.
- `members.is_admin` 은 트리거로 막아 SQL Editor 에서만 바꿀 수 있다.
- 데이터를 실제로 보호하려면 Supabase Auth(로그인)를 붙이고 쓰기 정책을 로그인한 멤버로 좁혀야 한다.
  아직 하지 않았다.

---

# React + TypeScript + Vite

This template provides a minimal setup to get React working in Vite with HMR and some ESLint rules.

Currently, two official plugins are available:

- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react) uses [Oxc](https://oxc.rs)
- [@vitejs/plugin-react-swc](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react-swc) uses [SWC](https://swc.rs/)

## React Compiler

The React Compiler is not enabled on this template because of its impact on dev & build performances. To add it, see [this documentation](https://react.dev/learn/react-compiler/installation).

## Expanding the ESLint configuration

If you are developing a production application, we recommend updating the configuration to enable type-aware lint rules:

```js
export default defineConfig([
  globalIgnores(['dist']),
  {
    files: ['**/*.{ts,tsx}'],
    extends: [
      // Other configs...

      // Remove tseslint.configs.recommended and replace with this
      tseslint.configs.recommendedTypeChecked,
      // Alternatively, use this for stricter rules
      tseslint.configs.strictTypeChecked,
      // Optionally, add this for stylistic rules
      tseslint.configs.stylisticTypeChecked,

      // Other configs...
    ],
    languageOptions: {
      parserOptions: {
        project: ['./tsconfig.node.json', './tsconfig.app.json'],
        tsconfigRootDir: import.meta.dirname,
      },
      // other options...
    },
  },
])
```

You can also install [eslint-plugin-react-x](https://github.com/Rel1cx/eslint-react/tree/main/packages/plugins/eslint-plugin-react-x) and [eslint-plugin-react-dom](https://github.com/Rel1cx/eslint-react/tree/main/packages/plugins/eslint-plugin-react-dom) for React-specific lint rules:

```js
// eslint.config.js
import reactX from 'eslint-plugin-react-x'
import reactDom from 'eslint-plugin-react-dom'

export default defineConfig([
  globalIgnores(['dist']),
  {
    files: ['**/*.{ts,tsx}'],
    extends: [
      // Other configs...
      // Enable lint rules for React
      reactX.configs['recommended-typescript'],
      // Enable lint rules for React DOM
      reactDom.configs.recommended,
    ],
    languageOptions: {
      parserOptions: {
        project: ['./tsconfig.node.json', './tsconfig.app.json'],
        tsconfigRootDir: import.meta.dirname,
      },
      // other options...
    },
  },
])
```
