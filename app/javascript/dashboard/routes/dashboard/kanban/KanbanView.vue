<script setup>
import { computed, ref, onMounted } from 'vue';
import { useRoute } from 'vue-router';

const route = useRoute();
const kanbanFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do KanbanWoot via proxy HTTPS
const kanbanUrl = computed(() => {
  const baseUrl = `${window.location.protocol}//${window.location.host}/kanbanwoot`;
  const attribute = route.query.attribute || route.query.kbw || 'status';
  return `${baseUrl}/?kbw=${attribute}&embed=true`;
});

const handleLoad = () => {
  isLoading.value = false;
  hasError.value = false;
};

const handleError = () => {
  isLoading.value = false;
  hasError.value = true;
};

onMounted(() => {
  setTimeout(() => {
    if (isLoading.value) {
      hasError.value = true;
      isLoading.value = false;
    }
  }, 10000);
});
</script>

<template>
  <div class="w-full h-full">
    <iframe
      ref="kanbanFrame"
      :src="kanbanUrl"
      class="w-full h-full border-0"
      allow="fullscreen"
      sandbox="allow-same-origin allow-scripts allow-popups allow-forms"
      @load="handleLoad"
      @error="handleError"
    />
  </div>
</template>
