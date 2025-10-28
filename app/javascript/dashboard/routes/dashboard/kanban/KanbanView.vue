<script setup>
import { computed, ref, onMounted } from 'vue';
import { useRoute } from 'vue-router';

const route = useRoute();
const kanbanFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do KanbanWoot - usar proxy HTTPS no mesmo domínio
const kanbanUrl = computed(() => {
  // Usar proxy reverso configurado no ingress
  const baseUrl = `${window.location.protocol}//${window.location.host}/kanbanwoot`;

  const attribute = route.query.attribute || route.query.kbw || 'status';
  return `${baseUrl}/?kbw=${attribute}`;
});

// Lidar com carregamento do iframe
const handleLoad = () => {
  isLoading.value = false;
  hasError.value = false;
};

// Lidar com erros do iframe
const handleError = () => {
  isLoading.value = false;
  hasError.value = true;
};

onMounted(() => {
  // Timeout para detectar se o iframe não carregou
  setTimeout(() => {
    if (isLoading.value) {
      hasError.value = true;
      isLoading.value = false;
    }
  }, 10000); // 10 segundos
});
</script>

<template>
  <!-- Iframe em tela cheia absoluta, sem bordas ou padding -->
  <iframe
    ref="kanbanFrame"
    :src="kanbanUrl"
    class="absolute inset-0 w-full h-full border-0"
    allow="fullscreen"
    sandbox="allow-same-origin allow-scripts allow-popups allow-forms"
    @load="handleLoad"
    @error="handleError"
  />
</template>
