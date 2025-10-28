<script setup>
import { onMounted } from 'vue';
import { useI18n } from 'vue-i18n';

const { t } = useI18n();

onMounted(() => {
  // Redirecionar para o KanbanWoot externo em nova aba
  window.open('http://195.35.19.73:3005', '_blank', 'noopener,noreferrer');
  // Voltar para a página anterior
  window.history.back();
});
</script>

<template>
  <div class="flex items-center justify-center h-full">
    <div class="text-center">
      <h2 class="text-xl font-semibold mb-4">{{ t('kanban.opening') }}</h2>
      <p class="text-gray-600">{{ t('kanban.opening_description') }}</p>
      <a
        href="http://195.35.19.73:3005"
        target="_blank"
        rel="noopener noreferrer"
        class="mt-4 inline-block px-4 py-2 bg-blue-500 text-white rounded hover:bg-blue-600"
      >
        {{ t('kanban.click_here') }}
      </a>
    </div>
  </div>
</template>
