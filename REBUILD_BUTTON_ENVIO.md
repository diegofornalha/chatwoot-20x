# Como Adicionar Botão "Envio em Massa" no Chatwoot

## ✅ O Que Foi Feito

Modifiquei o arquivo:
```
app/javascript/dashboard/components/widgets/WootWriter/ReplyBottomPanel.vue
```

Adicionado:
- Botão "Envio em Massa" (verde) ao lado do botão "Enviar"
- Método `openDisparador()` que abre https://disparador.agentesintegrados.com em nova aba

## 🔧 Para Aplicar as Mudanças

### Opção 1: Rebuild da Imagem Docker (Recomendado)

```bash
cd /home/agents/chatwoot-20x

# Build da imagem
docker build -t chatwoot:custom .

# Import para K3s
docker save chatwoot:custom | sudo k3s ctr images import -

# Atualizar deployment
kubectl set image deployment/chatwoot-web chatwoot-web=chatwoot:custom -n chatwoot

# Aguardar deploy
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

### Opção 2: Build dos Assets Apenas (Mais Rápido)

Se o Chatwoot estiver rodando em modo development:

```bash
cd /home/agents/chatwoot-20x
pnpm build
```

Mas como está em produção no K8s, precisa rebuild da imagem.

## 📝 Mudanças Feitas

### ReplyBottomPanel.vue

**Antes:**
```vue
<div class="right-wrap">
  <NextButton :label="sendButtonText" @click="onSend" />
</div>
```

**Depois:**
```vue
<div class="right-wrap">
  <NextButton
    label="Envio em Massa"
    color="green"
    @click="openDisparador"
  />
  <NextButton :label="sendButtonText" @click="onSend" />
</div>
```

**Método adicionado:**
```javascript
openDisparador() {
  window.open('https://disparador.agentesintegrados.com', '_blank');
}
```

## 🎯 Resultado Final

**Ao enviar mensagem, usuário verá:**
- Botão **"Envio em Massa"** (verde) - Abre Disparador
- Botão **"Enviar"** ou **"Reply"** (azul) - Envia mensagem normal

## ⚠️ Nota

Como requer rebuild do Chatwoot (processo demorado), você pode:

1. **Fazer rebuild quando tiver tempo**
2. **Ou** usar o Disparador via:
   - URL direta: https://disparador.agentesintegrados.com
   - Sidebar Dashboard App (já configurado)

---

**O código está pronto! Só falta buildar a imagem do Chatwoot.**
